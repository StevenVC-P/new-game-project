class_name TownHalls
extends RefCounted

# Halls given over to a purpose (docs/PRODUCTION_LINES_AS_BUILT.md, Halls and what they're for): the town's
# institutions. A meeting hall keeps the by-laws; the player may give any hall over to a school, a shrine, a
# bathhouse, a guildhall, an alehouse or a drill hall.
#
# - The town sets out to make what furnishes it, and it opens once the community has given all of it. It takes
#   something every month after. Without, it stands shut.
# - A family keeps it: one that lives by what it is for, with a grown hand to spare. That hand does no other work,
#   and the family is thought better of. The hall takes its first keeper's name, and has it for good.
# - Each does one thing for the town, more as it grows old: a hall open ten years has a name of its own.
# - The young learn there. Families slowly take up its values, and those who found a home or move here lean to them.
# - Once a year the player may have it hold its day: a meal for the town, and a season's teaching in one.
#
# Kept in City.product_lines["halls"], {building id: {"for", "keeper", "name", "since" (day), "open", "months" (open),
# "held" (day), "lacks" ({good: amount}, until
# it is furnished)}}, so a town without the lines keeps nothing.

const KEY: String = "halls"

static func is_on(city: City) -> bool:
	return city != null and ProductLines.is_on(city) and city.social.enabled

static func get_table(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

static func get_purposes() -> Array:
	return EconomyBalance.HALLS.keys()

static func get_halls(city: City) -> Array[Building]:
	return city.buildings.filter(func(b: Building) -> bool: return b.is_meeting_hall())

static func get_record(city: City, building: Building) -> Dictionary:
	return get_table(city).get(str(building.id), {})

# Whether a hall still serves as the meeting hall (TownPolicies).
static func is_plain(city: City, building: Building) -> bool:
	return get_record(city, building).is_empty()

static func get_open(city: City) -> Array:
	return get_table(city).values().filter(func(record: Dictionary) -> bool: return bool(record["open"])) if is_on(city) else []

# How much a purpose does here: 0 with no such hall open, 1 with a new one, more with an old one.
static func get_strength(city: City, purpose: String) -> float:
	var most: float = 0.0
	if city == null or get_table(city).is_empty():
		return most
	for record: Dictionary in get_open(city):
		if record["for"] == purpose:
			most = maxf(most, get_age_factor(record))
	return most

static func get_age_factor(record: Dictionary) -> float:
	return 1.0 + EconomyBalance.HALL_AGE_BONUS * float(mini(EconomyBalance.HALL_AGES.size(), get_age(record)))

# 0 new, 1 known, 2 old and honoured.
static func get_age(record: Dictionary) -> int:
	return EconomyBalance.HALL_AGES.filter(func(years: int) -> bool: return int(record["months"]) >= years * 12).size()

# --- What each does -----------------------------------------------------------------------------------------

# Children take more of the family's trades with them (HouseholdEconomy.ensure_seeded).
static func get_teaching(city: City) -> float:
	return EconomyBalance.HALL_SCHOOL_TEACHES * get_strength(city, "school")

# Everyone learns a trade faster (HouseholdEconomy.learn).
static func get_practice(city: City) -> float:
	return 1.0 + EconomyBalance.HALL_GUILD_PRACTICE * get_strength(city, "guildhall")

# Fevers are fewer (WayOfLife.get_fever_chance).
static func get_fever(city: City) -> float:
	return maxf(0.1, 1.0 - EconomyBalance.HALL_BATH_FEVER * get_strength(city, "bathhouse"))

# What drill teaches (MilitarySkill.drill), and whether skill keeps today rather than rusting.
static func get_drill(city: City) -> float:
	return 1.0 + EconomyBalance.HALL_DRILL * get_strength(city, "drill_hall")

static func keeps_skill(city: City) -> bool:
	return city.construction.day % 2 == 0 and get_strength(city, "drill_hall") > 0.0

# The worst quarrels are talked through at the shrine; at the alehouse, those who hardly know each other drink together.
static func bring_together(city: City) -> void:
	var quarrels: Array[Dictionary] = []
	var strangers: Array[Dictionary] = []
	for household: Household in city.households:
		for other: Household in city.social.get_known_households(household):
			if other.id <= household.id:
				continue
			var between: int = mini(HouseholdMemory.get_disposition(household, other.id), HouseholdMemory.get_disposition(other, household.id))
			if between < 0:
				quarrels.append({"pair": [household, other], "between": between})
			elif between == 0:
				strangers.append({"pair": [household, other], "between": hash([city.founding_seed, household.id, other.id, city.construction.day])})
	for work: Array in [["shrine", quarrels, "Made peace at the shrine", "-"], ["alehouse", strangers, "Drank together at the alehouse", ""]]:
		var pairs: Array[Dictionary] = work[1]
		pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a["between"] < b["between"] or (a["between"] == b["between"] and [a["pair"][0].id, a["pair"][1].id] < [b["pair"][0].id, b["pair"][1].id]))
		for entry: Dictionary in pairs.slice(0, roundi(EconomyBalance.HALL_PAIRS * get_strength(city, work[0]))):
			var pair: Array = entry["pair"]
			HouseholdMemory.touch_tie(city, pair[0], pair[1], 1, work[2], 0, work[3])
			HouseholdMemory.touch_tie(city, pair[1], pair[0], 1, work[2], 0, work[3])

# The values those who found a home or move here lean to (CultureValues.inherit_profile's counts).
static func lean(city: City, counts: Dictionary) -> Dictionary:
	var open: Array = get_open(city)
	if open.is_empty():
		return counts
	var leaning: Dictionary = counts.duplicate()
	for record: Dictionary in open:
		for value: String in EconomyBalance.HALLS[record["for"]]["teaches"]:
			leaning[value] = int(leaning.get(value, 0)) + roundi(EconomyBalance.HALL_LEANS * get_age_factor(record))
	return leaning

static func teach(city: City, record: Dictionary, evidence: float) -> void:
	var values: Array = EconomyBalance.HALLS[record["for"]]["teaches"]
	for household: Household in city.households:
		if get_view(household, record["for"]) < 0:
			continue
		var held: Array = values.filter(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0)
		var from: Array = held if not held.is_empty() else values
		var value: String = from[household.id % from.size()]
		if HouseholdCharacter.get_strength(household, value) < EconomyBalance.HALL_TEACHES_MOST:
			HouseholdMemory.add_evidence(city, household, value, evidence, "Years with %s in the town" % name_hall(record))

# --- Giving a hall over -------------------------------------------------------------------------------------

# How a family takes to a purpose: 1 gladly, -1 against its grain.
static func get_view(household: Household, purpose: String) -> int:
	var view: int = 0
	for value: String in EconomyBalance.HALLS[purpose]["teaches"]:
		view += HouseholdCharacter.get_strength(household, value)
	for value: String in EconomyBalance.HALLS[purpose]["against"]:
		view -= HouseholdCharacter.get_strength(household, value)
	return signi(view)

static func count_views(city: City, purpose: String, view: int) -> int:
	return city.households.filter(func(h: Household) -> bool: return get_view(h, purpose) == view).size()

# Furnishings this land and its trades can't make, so only trade could bring them.
static func get_unmade(city: City, purpose: String) -> Array:
	return EconomyBalance.HALLS[purpose]["opens"].keys().filter(func(good: String) -> bool: return good != "tools" and TownLedger.get_community(city, good) <= 0 and not ProductLines.is_made_here(city, good))

# "" when the town can give this hall over to it, else why not.
static func get_why_not(city: City, building: Building, purpose: String) -> String:
	if get_table(city).values().any(func(record: Dictionary) -> bool: return record["for"] == purpose):
		return "the town has one"
	if not is_plain(city, building):
		return "this hall is given over already"
	if city.households.size() < (get_table(city).size() + 1) * EconomyBalance.HALL_FAMILIES:
		return "it takes %d families to keep another" % ((get_table(city).size() + 1) * EconomyBalance.HALL_FAMILIES)
	if choose_keeper(city, purpose) == null:
		return "no family has a hand to spare"
	return ""

static func give_over(city: City, building: Building, purpose: String) -> bool:
	if not is_on(city) or not get_purposes().has(purpose) or get_why_not(city, building, purpose) != "":
		return false
	var record: Dictionary = {"for": purpose, "keeper": -1, "name": "", "since": city.construction.day, "open": false, "months": 0, "held": -1, "lacks": EconomyBalance.HALLS[purpose]["opens"].duplicate()}
	ProductLines.get_table(city, KEY)[str(building.id)] = record
	if not furnish(city, record):
		city.settlement.record("hall_for_%s_%d" % [purpose, city.construction.day], "The town set about furnishing a %s" % EconomyBalance.HALLS[purpose]["name"])
	return true

# Gives what the community has of what a hall still lacks; with all of it and a keeper, the hall opens.
static func furnish(city: City, record: Dictionary) -> bool:
	var lacks: Dictionary = record["lacks"]
	for good: String in lacks.keys():
		var given: int = mini(int(lacks[good]), TownLedger.get_community(city, good))
		if given > 0:
			city.remove_resource(good, given, "hall")
			lacks[good] = int(lacks[good]) - given
		if int(lacks[good]) <= 0:
			lacks.erase(good)
	var purpose: String = record["for"]
	var keeper: Household = choose_keeper(city, purpose)
	if not lacks.is_empty() or keeper == null:
		return false
	record.erase("lacks")
	record["open"] = true
	record["name"] = FamilyNames.get_lineage(city, keeper)
	set_keeper(city, record, keeper)
	for household: Household in city.households:
		household.contentment = clampi(household.contentment + get_view(household, purpose), 0, EconomyBalance.MAX_CONTENTMENT)
	city.settlement.record("hall_%s_%d" % [purpose, city.construction.day], "%s opened its doors, kept by %s" % [capitalize(name_hall(record)), city.get_household_label(keeper.id)])
	return true

# A plain meeting hall again. Those who held with it take it hard once it has a name.
static func take_back(city: City, building: Building) -> void:
	var record: Dictionary = get_record(city, building)
	if record.is_empty():
		return
	close(city, str(building.id), "was closed")

static func close(city: City, key: String, how: String) -> void:
	var record: Dictionary = get_table(city)[key]
	if record.has("lacks"):
		# What was given is not given back.
		get_table(city).erase(key)
		return
	if get_age(record) > 0:
		for household: Household in city.households:
			if get_view(household, record["for"]) > 0:
				household.contentment = maxi(0, household.contentment - 1)
	release_keeper(city, record)
	get_table(city).erase(key)
	city.settlement.record("hall_closed_%d" % city.construction.day, "%s %s, after %d years" % [capitalize(name_hall(record)), how, int(record["months"]) / 12])
	city.update_worker_counts()

# --- The keeper ---------------------------------------------------------------------------------------------

static func is_keeping(household: Household) -> bool:
	return household.wounds.any(func(wound: Dictionary) -> bool: return bool(wound.get("keeper", false)))

static func can_keep(household: Household) -> bool:
	return household.working_adults >= 2 and household.wounds.is_empty()

# The family that most lives by it, with two grown hands or more: the one with the best name of those alike.
static func choose_keeper(city: City, purpose: String) -> Household:
	var best: Household = null
	var best_score: float = -INF
	for household: Household in city.households:
		if not can_keep(household):
			continue
		var score: float = float(household.standing) * 0.5 + float(household.working_adults)
		for value: String in EconomyBalance.HALLS[purpose]["teaches"]:
			score += 2.0 * float(HouseholdCharacter.get_strength(household, value))
		for value: String in EconomyBalance.HALLS[purpose]["against"]:
			score -= 4.0 * float(HouseholdCharacter.get_strength(household, value))
		if score > best_score:
			best = household
			best_score = score
	return best

# The keeper's hand is off its family's work as a wounded one's is (Household.get_fit_adults).
static func set_keeper(city: City, record: Dictionary, household: Household) -> void:
	record["keeper"] = household.id
	household.wounds.append({"days": EconomyBalance.HALL_KEEPER_DAYS, "severe": false, "grown_child": false, "keeper": true})
	city.update_worker_counts()

static func release_keeper(city: City, record: Dictionary) -> void:
	var keeper: Household = city.get_household_by_id(int(record["keeper"]))
	if keeper != null:
		keeper.wounds = keeper.wounds.filter(func(wound: Dictionary) -> bool: return not bool(wound.get("keeper", false)))
	record["keeper"] = -1

# The keeper stays on month by month. One that has left, or has only one hand left, is followed by another.
static func keep_on(city: City, record: Dictionary) -> bool:
	var keeper: Household = city.get_household_by_id(int(record["keeper"]))
	if keeper != null and keeper.working_adults >= 2:
		var stays: Array = keeper.wounds.filter(func(wound: Dictionary) -> bool: return bool(wound.get("keeper", false)))
		if stays.is_empty():
			set_keeper(city, record, keeper)
		else:
			stays[0]["days"] = EconomyBalance.HALL_KEEPER_DAYS
		return true
	release_keeper(city, record)
	var next: Household = choose_keeper(city, record["for"])
	if next == null:
		return false
	set_keeper(city, record, next)
	city.settlement.record("hall_keeper_%s_%d" % [record["for"], city.construction.day], "%s took over the keeping of %s" % [city.get_household_label(next.id), name_hall(record)])
	return true

# --- The month ----------------------------------------------------------------------------------------------

# What a hall takes each month of a good, by the size of the town.
static func get_upkeep(city: City, purpose: String, good: String) -> int:
	return ceili(float(EconomyBalance.HALLS[purpose]["takes"].get(good, 0)) * float(maxi(1, city.households.size())) / float(EconomyBalance.HALL_TAKES_PER))

# The first of the goods that would do that the community has enough of; "" for none.
static func get_supply(city: City, purpose: String) -> String:
	for good: String in EconomyBalance.HALLS[purpose]["takes"]:
		if TownLedger.get_community(city, good) >= get_upkeep(city, purpose, good):
			return good
	return ""

# What the town sets out to make for its halls (ProductLines.get_target).
static func get_wanted(city: City, good: String) -> float:
	var wanted: int = 0
	for record: Dictionary in get_table(city).values():
		wanted += get_upkeep(city, record["for"], good) * EconomyBalance.HALL_STOCK_MONTHS + int((record.get("lacks", {}) as Dictionary).get(good, 0))
	return float(wanted)

static func advance_month(city: City) -> void:
	if not is_on(city) or get_table(city).is_empty():
		return
	for key: String in get_table(city).keys():
		if not city.buildings.any(func(b: Building) -> bool: return str(b.id) == key):
			close(city, key, "fell out of use")
	for record: Dictionary in get_table(city).values():
		if record.has("lacks"):
			furnish(city, record)
			continue
		var was: bool = bool(record["open"])
		var good: String = get_supply(city, record["for"])
		record["open"] = keep_on(city, record) and good != ""
		if not record["open"]:
			if was:
				city.settlement.record("hall_shut_%s_%d" % [record["for"], city.construction.day], "%s shut its doors for want of %s" % [capitalize(name_hall(record)), "supplies" if good == "" else "a keeper"])
			continue
		city.remove_resource(good, get_upkeep(city, record["for"], good), "hall")
		var age: int = get_age(record)
		record["months"] = int(record["months"]) + 1
		if get_age(record) > age:
			city.settlement.record("hall_age_%s_%d" % [record["for"], get_age(record)], "%s had been open %d years, and was spoken of in other towns" % [capitalize(name_hall(record)), int(record["months"]) / 12])
		var keeper: Household = city.get_household_by_id(int(record["keeper"]))
		city.social.adjust_standing(keeper, EconomyBalance.HALL_KEEPER_STANDING)
		teach(city, record, EconomyBalance.HALL_EVIDENCE)
	bring_together(city)

# --- Its day ------------------------------------------------------------------------------------------------

static func get_day_cost(city: City) -> int:
	return city.get_food_consumption_for_population(city.get_total_population()) * EconomyBalance.HALL_DAY_MEALS

static func get_day_wait(city: City, record: Dictionary) -> int:
	return 0 if int(record["held"]) < 0 else maxi(0, int(record["held"]) + EconomyBalance.HALL_DAY_EVERY - city.construction.day)

static func hold_day(city: City, building: Building) -> bool:
	var record: Dictionary = get_record(city, building)
	if record.is_empty() or not bool(record["open"]) or get_day_wait(city, record) > 0 or TownLedger.get_community(city, "food") < get_day_cost(city):
		return false
	city.remove_resource("food", get_day_cost(city), "feast")
	record["held"] = city.construction.day
	for household: Household in city.households:
		if get_view(household, record["for"]) >= 0:
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
	teach(city, record, EconomyBalance.HALL_DAY_EVIDENCE)
	city.settlement.record("hall_day_%s_%d" % [record["for"], city.construction.day], "The town kept %s, and ate together" % EconomyBalance.HALLS[record["for"]]["day"])
	return true

# --- For the player -----------------------------------------------------------------------------------------

static func capitalize(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1)

# "the Harrow school"; once it is old, "the old Harrow school".
static func name_hall(record: Dictionary) -> String:
	if record["name"] == "":
		return "the new %s" % EconomyBalance.HALLS[record["for"]]["name"]
	return "the %s%s %s" % ["old " if get_age(record) >= 2 else "", record["name"], str(EconomyBalance.HALLS[record["for"]]["name"])]

static func describe_goods(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for good: String in goods:
		parts.append("%d %s" % [int(goods[good]), ProductLines.name_good(good)])
	return " and ".join(parts)

static func describe_upkeep(city: City, purpose: String) -> String:
	var parts: Array[String] = []
	for good: String in EconomyBalance.HALLS[purpose]["takes"]:
		parts.append("%d %s" % [get_upkeep(city, purpose, good), ProductLines.name_good(good)])
	return " or ".join(parts)

# {"hall": building id, "for": purpose}, {"hall", "close": true} or {"hall", "day": true} (TownDefense.set_training).
static func answer(city: City, change: Dictionary) -> void:
	if not change.has("hall") or not is_on(city):
		return
	for building: Building in get_halls(city):
		if building.id == int(change["hall"]):
			if change.has("for"):
				give_over(city, building, str(change["for"]))
			elif change.has("close"):
				take_back(city, building)
			elif change.has("day"):
				hold_day(city, building)
			return

# The building's own panel (ProductionRequirementHelper).
static func get_building_lines(city: City, building: Building) -> Array[String]:
	var lines: Array[String] = []
	if building.is_meeting_hall() and is_on(city):
		var record: Dictionary = get_record(city, building)
		lines.append("A plain hall. It can be given over to a purpose on the Community page" if record.is_empty() else "%s: %s" % [capitalize(name_hall(record)), describe_record(city, record)])
	return lines

static func describe_record(city: City, record: Dictionary) -> String:
	if record.has("lacks"):
		return "being furnished; it still wants %s." % describe_goods(record["lacks"]) if not (record["lacks"] as Dictionary).is_empty() else "furnished, and waiting for a family with a hand to spare to keep it."
	var years: int = int(record["months"]) / 12
	var keeper: String = "no one to keep it" if int(record["keeper"]) < 0 else "kept by %s" % city.get_household_label(int(record["keeper"]))
	return "%s, %s." % ["open %s" % ("%d year%s" % [years, "" if years == 1 else "s"] if years > 0 else "since this year") if record["open"] else "shut", keeper]

static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "Halls and what they're for"}]
	var halls: Array[Building] = get_halls(city)
	if halls.is_empty():
		blocks.append({"kind": "card", "title": "No hall yet", "lines": ["With a meeting hall built (Planning page), the town can give it over to a school, a shrine, a bathhouse, a guildhall, an alehouse or a drill hall."], "muted": ["Each changes what the town is good at, and what its children grow up to value."]})
	for building: Building in halls:
		blocks.append(get_plain_card(city, building) if is_plain(city, building) else get_card(city, building))
	return blocks

static func get_card(city: City, building: Building) -> Dictionary:
	var record: Dictionary = get_record(city, building)
	var purpose: Dictionary = EconomyBalance.HALLS[record["for"]]
	if record.has("lacks"):
		return {"kind": "card", "title": capitalize(name_hall(record)), "tag": "being furnished", "lines": [capitalize(describe_record(city, record)), "The community gives what it has each month, and the town sets out to make the rest."], "buttons": [{"text": "Make it a plain hall again", "action": {"action": "train", "hall": building.id, "close": true}}], "columns": 1}
	var lines: Array = [capitalize(describe_record(city, record)), "%s." % purpose["does"], "Takes %s a month from the community.%s" % [describe_upkeep(city, record["for"]), "" if get_supply(city, record["for"]) != "" else " It has neither to give next month." if purpose["takes"].size() > 1 else " It has none to give next month."]]
	var buttons: Array = []
	var wait: int = get_day_wait(city, record)
	if wait > 0:
		lines.append("%s comes round again in %d days." % [capitalize(purpose["day"]), wait])
	elif record["open"]:
		var cost: int = get_day_cost(city)
		if TownLedger.get_community(city, "food") >= cost:
			buttons.append({"text": "Keep %s (%d food)" % [purpose["day"], cost], "action": {"action": "train", "hall": building.id, "day": true}})
		else:
			lines.append("Keeping %s would take %d food from the community." % [purpose["day"], cost])
	buttons.append({"text": "Make it a plain hall again", "action": {"action": "train", "hall": building.id, "close": true}})
	return {"kind": "card", "title": capitalize(name_hall(record)), "tag": ["", "known", "honoured"][get_age(record)] if record["open"] else "being furnished" if record.has("lacks") else "shut", "lines": lines, "buttons": buttons, "columns": 1}

static func get_plain_card(city: City, building: Building) -> Dictionary:
	var lines: Array = ["Give it over to a purpose? It would no longer keep the by-laws."]
	var buttons: Array = []
	for purpose: String in get_purposes():
		var hall: Dictionary = EconomyBalance.HALLS[purpose]
		var why: String = get_why_not(city, building, purpose)
		if why == "the town has one":
			continue
		lines.append("%s: %s. Takes %s to open, then %s a month.%s" % [capitalize(str(hall["name"])), str(hall["does"]).to_lower(), describe_goods(hall["opens"]), describe_upkeep(city, purpose), "" if why == "" else " Not yet: %s." % why] + ("" if get_unmade(city, purpose).is_empty() else " No one here makes %s: it must come by trade." % " or ".join(get_unmade(city, purpose).map(ProductLines.name_good))))
		if why == "":
			buttons.append({"text": "%s: %d glad, %d against" % [capitalize(str(hall["name"])), count_views(city, purpose, 1), count_views(city, purpose, -1)], "action": {"action": "train", "hall": building.id, "for": purpose}})
	return {"kind": "card", "title": "A meeting hall", "lines": lines, "buttons": buttons, "columns": 1, "muted": ["One grown hand of a family keeps it and does no other work. The longer a hall is open, the more it does and the more the town's children take after it."]}
