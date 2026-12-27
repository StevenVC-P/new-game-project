class_name WayOfLife
extends RefCounted

# What living with things does to a family, and to a town (docs/PRODUCTION_LINES_AS_BUILT.md, Ways of life). HomeNeeds
# says which of the seven needs each home has met; this says what each is for, and how families become what they live.
#
# - Each need does something of its own. Light: evenings to practise by. Washing: fewer fevers. Comfort: more
#   children. A table: neighbours fed at it, and friends made. Treats: old grudges dropped over them, and a harvest
#   feast. Beauty: standing. Learning: children who know more of the family's trade.
# - Families want what their values call for, and spend more on it; some want no part of a thing.
# - A family that has lived with a need for a year has a way of life: the need it has lived with longest, that it
#   wants, that the town honours or that friends live by. Living it slowly teaches its values (HouseholdMemory). A
#   home long without any of them makes a virtue of plain living.
# - A way enough homes share gives the town a name after some years. A name draws families who live so, and its
#   things fetch more in other towns.
# - The player decides what the town honours, once a year at most: more is made of it, and families are pleased or not.
#
# Kept in City.product_lines["way"], so a town without the lines keeps nothing: "homes" ({household id: {"lived":
# {need: months}, "plain": months, "way"}}), "honours", "honoured_day", "points", "name", "since", "feast" (year). The
# comparison meta "no_ways" turns it off.

const KEY: String = "way"
const PLAIN: String = "plain"

static func is_on(city: City) -> bool:
	return city != null and HomeNeeds.is_on(city) and city.social.enabled and not city.has_meta("no_ways")

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

static func get_home(city: City, household: Household) -> Dictionary:
	return (get_state(city).get("homes", {}) as Dictionary).get(str(household.id), {})

static func get_way(city: City, household: Household) -> String:
	return str(get_home(city, household).get("way", ""))

static func get_lived(city: City, household: Household, need: String) -> int:
	return int((get_home(city, household).get("lived", {}) as Dictionary).get(need, 0))

# Whether the home has a need met today and it does what it is for.
static func helps(city: City, household: Household, need: String) -> bool:
	return is_on(city) and HomeNeeds.has(city, household, need)

# --- What families want -------------------------------------------------------------------------------------

# How much a family's values call for a need: below 0, it wants no part of it.
static func get_taste(household: Household, need: String) -> int:
	var taste: int = 0
	for value: String in EconomyBalance.WAY_WANTS.get(need, []):
		taste += HouseholdCharacter.get_strength(household, value)
	for value: String in EconomyBalance.WAY_SPURNS.get(need, []):
		taste -= HouseholdCharacter.get_strength(household, value)
	return taste

# What each household wants, kept until its values change: it is asked thousands of times a month, by way of what a
# home would spend. Never saved; worked out again from the values alone.
static var _wants: Dictionary = {}
const WANTS_KEPT: int = 4000

# The needs that matter most to it, dearest first, two at most.
static func get_wants(household: Household) -> Array:
	return get_leanings(household)["wants"]

# {"values" (what they were worked out from), "wants", "spurns"}. Not to be changed by whoever asks.
static func get_leanings(household: Household) -> Dictionary:
	var values: int = hash([household.values, household.value_strengths])
	var kept: Dictionary = _wants.get(household.get_instance_id(), {})
	if not kept.is_empty() and int(kept["values"]) == values:
		return kept
	if _wants.size() > WANTS_KEPT:
		_wants.clear()
	kept = {"values": values, "wants": find_wants(household), "spurns": HomeNeeds.get_needs().filter(func(need: String) -> bool: return get_taste(household, need) < 0)}
	_wants[household.get_instance_id()] = kept
	return kept

static func find_wants(household: Household) -> Array:
	var wants: Array = HomeNeeds.get_needs().filter(func(need: String) -> bool: return get_taste(household, need) > 0)
	wants.sort_custom(func(a: String, b: String) -> bool:
		var first: int = get_taste(household, a)
		var second: int = get_taste(household, b)
		return first > second or (first == second and HomeNeeds.get_needs().find(a) < HomeNeeds.get_needs().find(b)))
	return wants.slice(0, EconomyBalance.WAY_WANTS_MOST)

# The order a home sees to its needs in: what it wants, then the rest. Not what it spurns.
static func get_order(city: City, household: Household) -> Array:
	if not is_on(city):
		return HomeNeeds.get_needs()
	var leanings: Dictionary = get_leanings(household)
	var order: Array = (leanings["wants"] as Array).duplicate()
	for need: String in HomeNeeds.get_needs():
		if not order.has(need) and not (leanings["spurns"] as Array).has(need):
			order.append(need)
	return order

# The part of what it has a home would spend on one thing.
static func get_spending(city: City, household: Household, need: String) -> float:
	if not is_on(city):
		return EconomyBalance.HOME_NEED_SPENDING
	return EconomyBalance.HOME_NEED_SPENDING * (EconomyBalance.WAY_SPENDS_MORE if get_wants(household).has(need) or get_honoured(city) == need else 1.0)

# --- What the town honours ----------------------------------------------------------------------------------

static func get_honoured(city: City) -> String:
	return str(get_state(city).get("honours", ""))

# Days until the town can honour something else, 0 when it can.
static func get_honour_wait(city: City) -> int:
	var state: Dictionary = get_state(city)
	return maxi(0, int(state["honoured_day"]) + EconomyBalance.WAY_HONOUR_DAYS - city.construction.day) if state.has("honoured_day") else 0

static func get_choices() -> Array:
	return HomeNeeds.get_needs() + [PLAIN]

static func honour(city: City, what: String) -> bool:
	if not is_on(city) or not (get_choices().has(what) or what == "") or what == get_honoured(city) or get_honour_wait(city) > 0:
		return false
	ProductLines.get_table(city, KEY)["honours"] = what
	ProductLines.get_table(city, KEY)["honoured_day"] = city.construction.day
	if what == "":
		return true
	for household: Household in city.households:
		var view: int = get_view(household, what)
		household.contentment = clampi(household.contentment + view, 0, EconomyBalance.MAX_CONTENTMENT)
	city.settlement.record("honours_%d" % city.construction.day, "The town set itself to honour %s" % EconomyBalance.WAY_PHRASES[what])
	return true

# How a family takes the town honouring this: 1 gladly, -1 against its grain.
static func get_view(household: Household, what: String) -> int:
	if what != PLAIN:
		return signi(get_taste(household, what))
	var plain: int = 0
	for value: String in EconomyBalance.WAY_TEACHES[PLAIN]:
		plain += HouseholdCharacter.get_strength(household, value)
	for value: String in EconomyBalance.WAY_PLAIN_RESENTED:
		plain -= HouseholdCharacter.get_strength(household, value)
	return signi(plain)

# How much more, or less, of a good for homes the town sets out to make (ProductLines.get_target).
static func get_making(city: City, good: String) -> float:
	var honoured: String = get_honoured(city)
	if honoured == "" or not is_on(city):
		return 1.0
	if honoured == PLAIN:
		return EconomyBalance.WAY_PLAIN_MAKES if get_need_of(good) != "" else 1.0
	return EconomyBalance.WAY_HONOURED_MAKES if get_need_of(good) == honoured else 1.0

static func get_need_of(good: String) -> String:
	for need: String in EconomyBalance.HOME_NEED_GOODS:
		if (EconomyBalance.HOME_NEED_GOODS[need] as Dictionary).has(good):
			return need
	return ""

# --- What each need does ------------------------------------------------------------------------------------

# Practice by lamplight (HouseholdEconomy.learn).
static func get_practice(city: City, household: Household) -> float:
	return EconomyBalance.WAY_LIGHT_PRACTICE if helps(city, household, "light") else 1.0

# Children taught at home take more of the family's trades with them (HouseholdEconomy.ensure_seeded).
static func get_teaching(city: City, parent: Household) -> float:
	return EconomyBalance.WAY_LEARNING_TEACHES if is_on(city) and get_lived(city, parent, "learning") >= EconomyBalance.WAY_LIVED else 0.0

# A child more likely in a comfortable home (City.get_birth_roll_chance).
static func get_birth_bonus(city: City, household: Household) -> int:
	return EconomyBalance.WAY_COMFORT_BIRTHS if helps(city, household, "comfort") else 0

# A month's chance of fever in a home: none in a small place, more as it fills, and more where it is about.
static func get_fever_chance(city: City, household: Household, ill_homes: int) -> float:
	var homes: int = city.households.size()
	if homes < EconomyBalance.WAY_FEVER_FAMILIES:
		return 0.0
	var crowd: float = minf(float(homes) / float(EconomyBalance.WAY_FEVER_FAMILIES), EconomyBalance.WAY_FEVER_CROWD)
	# What is about: the ill among them, and any quarter with fever beyond the gate.
	var about: float = 1.0 + EconomyBalance.WAY_FEVER_SPREADS * float(ill_homes) / float(homes)
	for quarter: Dictionary in QuarterTroubles.get_ill(city):
		about += EconomyBalance.WAY_FEVER_FROM_QUARTER * (0.2 if QuarterTroubles.is_shut(city, quarter) else 1.0)
	return EconomyBalance.WAY_FEVER * crowd * about * (EconomyBalance.WAY_FEVER_WASHED if helps(city, household, "washing") else 1.0) * TownHalls.get_fever(city) * TownLaws.get_factor(city, "fever")

static func is_ill(household: Household) -> bool:
	return household.wounds.any(func(wound: Dictionary) -> bool: return bool(wound.get("ill", false)))

static func count_ill(city: City) -> int:
	return city.households.filter(is_ill).size()

static func spread_fever(city: City, month: int) -> void:
	var ill: int = count_ill(city)
	var struck: int = 0
	for household: Household in city.households:
		if is_ill(household):
			continue
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([city.founding_seed, household.id, month, "fever"])
		if rng.randf() >= get_fever_chance(city, household, ill):
			continue
		struck += 1
		household.wounds.append({"days": EconomyBalance.WAY_FEVER_DAYS, "severe": false, "grown_child": false, "ill": true})
		if household.young_children > 0 and HouseholdMortality.is_on(city) and rng.randf() < EconomyBalance.WAY_FEVER_KILLS:
			HouseholdMortality.die(city, household, HouseholdMortality.FEVER, 0)
	if struck > 0:
		city.update_worker_counts()
	if struck >= EconomyBalance.WAY_FEVER_TOLD:
		city.settlement.record("fever_%d" % month, "Fever went through the town: %d homes fell ill" % struck)

# A home with a table feeds a neighbour it knows least, or one it is at odds with if there is a treat to share.
static func host(city: City, household: Household, month: int) -> void:
	if not helps(city, household, "table") or household.short_days_this_month > 0:
		return
	var known: Array[Household] = city.social.get_known_households(household).filter(func(other: Household) -> bool: return other != household)
	if known.is_empty():
		return
	var treats: bool = HomeNeeds.has(city, household, "treats")
	known.sort_custom(func(a: Household, b: Household) -> bool:
		var first: int = HouseholdMemory.get_disposition(household, a.id)
		var second: int = HouseholdMemory.get_disposition(household, b.id)
		return first < second or (first == second and a.id < b.id))
	var guest: Household = known[0]
	if not treats:
		var civil: Array[Household] = known.filter(func(other: Household) -> bool: return HouseholdMemory.get_disposition(household, other.id) >= 0)
		if civil.is_empty():
			return
		guest = civil[(household.id + month) % civil.size()]
	for pair: Array in [[household, guest], [guest, household]]:
		if HouseholdMemory.get_disposition(pair[0], pair[1].id) < EconomyBalance.WAY_TABLE_FRIENDS:
			HouseholdMemory.touch_tie(city, pair[0], pair[1], 1, "Ate at one table", 0, "-" if treats else "")

# After harvest, if most homes have something for it and no one is short.
static func feast(city: City, month: int) -> void:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var housed: Array[Household] = HomeNeeds.get_housed(city)
	if month % 12 != EconomyBalance.WAY_FEAST_MONTH or housed.is_empty() or city.resources["food_shortage"] == true:
		return
	var bringing: Array[Household] = housed.filter(func(h: Household) -> bool: return HomeNeeds.has(city, h, "treats"))
	if bringing.size() * 2 < housed.size():
		return
	state["feast"] = month / 12
	for household: Household in housed:
		if get_taste(household, "treats") >= 0:
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
	city.settlement.record("feast_%d" % month, "A harvest feast: %d of %d homes brought something to it" % [bringing.size(), housed.size()])

# --- The month ----------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var month: int = int(city.resources.get("migration_month_index", 0))
	var homes: Dictionary = get_homes_table(city)
	for key: String in homes.keys():
		if city.get_household_by_id(int(key)) == null:
			homes.erase(key)
	for household: Household in HomeNeeds.get_housed(city):
		live(city, household, month)
		host(city, household, month)
		if helps(city, household, "beauty"):
			city.social.adjust_standing(household, EconomyBalance.WAY_BEAUTY_STANDING)
	feast(city, month)
	spread_fever(city, month)
	if month % 12 == 0:
		review(city)

static func get_homes_table(city: City) -> Dictionary:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	if not state.has("homes"):
		state["homes"] = {}
	return state["homes"]

# What the home lived with this month, and what that makes of its family.
static func live(city: City, household: Household, month: int) -> void:
	var homes: Dictionary = get_homes_table(city)
	if not homes.has(str(household.id)):
		homes[str(household.id)] = {"lived": {}, "plain": 0, "way": ""}
	var home: Dictionary = homes[str(household.id)]
	var met: Array = HomeNeeds.get_met(city, household)
	var missed: bool = false
	for need: String in HomeNeeds.get_needs():
		var lived: int = int(home["lived"].get(need, 0))
		if need in get_wants(household) and not met.has(need) and lived >= EconomyBalance.WAY_MISSED:
			missed = true
		home["lived"][need] = clampi(lived + (1 if met.has(need) else -1), 0, EconomyBalance.WAY_LIVED_MOST)
	# Going without in hunger is only hardship. Plain living is a full larder and an empty shelf.
	home["plain"] = clampi(int(home["plain"]) + (1 if met.is_empty() and household.short_days_this_month == 0 else -2), 0, EconomyBalance.WAY_LIVED_MOST)
	home["way"] = choose_way(city, household, home)
	if month % 3 == 0:
		var wants: Array = get_wants(household)
		if missed:
			household.contentment = maxi(0, household.contentment - 1)
		elif not wants.is_empty() and wants.all(func(need: String) -> bool: return met.has(need)) and household.contentment < EconomyBalance.WAY_CONTENT:
			household.contentment += 1
	if home["way"] != "":
		teach(city, household, home["way"])

static func choose_way(city: City, household: Household, home: Dictionary) -> String:
	var best: String = ""
	var best_score: float = 0.0
	for need: String in HomeNeeds.get_needs():
		if int(home["lived"].get(need, 0)) < EconomyBalance.WAY_LIVED or get_taste(household, need) < 0:
			continue
		var score: float = get_pull(city, household, need, int(home["lived"][need])) + (EconomyBalance.WAY_KEPT if home["way"] == need else 0.0)
		if score > best_score:
			best = need
			best_score = score
	return PLAIN if best == "" and int(home["plain"]) >= EconomyBalance.WAY_LIVED else best

static func get_pull(city: City, household: Household, need: String, lived: int) -> float:
	var friends: bool = household.ties.any(func(tie: Dictionary) -> bool:
		var other: Household = city.get_household_by_id(int(tie["with"]))
		return other != null and int(tie["disposition"]) > 0 and other.standing > 0 and get_way(city, other) == need)
	return float(lived) / float(EconomyBalance.WAY_LIVED_MOST) + EconomyBalance.WAY_TASTE * float(get_taste(household, need)) + (EconomyBalance.WAY_HONOURED if get_honoured(city) == need else 0.0) + (EconomyBalance.WAY_ADMIRED if friends else 0.0)

# Living a way adds evidence for one of its values: one the family holds, or the one nearest its own. Daily life
# alone makes no value the family's defining one.
static func teach(city: City, household: Household, way: String) -> void:
	var values: Array = EconomyBalance.WAY_TEACHES[way]
	var held: Array = values.filter(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, value) > 0)
	var free: Array = values.filter(func(value: String) -> bool: return HouseholdCharacter.get_strength(household, HouseholdCharacter.get_opposite(value)) == 0)
	var from: Array = held if not held.is_empty() else (free if not free.is_empty() else values)
	var value: String = from[household.id % from.size()]
	if HouseholdCharacter.get_strength(household, value) < EconomyBalance.WAY_TEACHES_MOST:
		HouseholdMemory.add_evidence(city, household, value, EconomyBalance.WAY_EVIDENCE, "Years of %s" % EconomyBalance.WAY_PHRASES[way])

# --- The town's name ----------------------------------------------------------------------------------------

static func get_known_as(city: City) -> String:
	return str(get_state(city).get("name", ""))

# "Ashford the Lamplit"; "" for none.
static func get_title(city: City) -> String:
	return "" if get_known_as(city) == "" else "%s %s" % [city.name, EconomyBalance.WAY_TITLES[get_known_as(city)]]

static func count_ways(city: City) -> Dictionary:
	var counts: Dictionary = {}
	for household: Household in HomeNeeds.get_housed(city):
		var way: String = get_way(city, household)
		if way != "":
			counts[way] = int(counts.get(way, 0)) + 1
	return counts

# Each year. A name is earned, and forgotten, over years.
static func review(city: City) -> void:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var points: Dictionary = state.get("points", {})
	var counts: Dictionary = count_ways(city)
	var housed: int = HomeNeeds.get_housed(city).size()
	for way: String in get_choices():
		var shared: bool = int(counts.get(way, 0)) >= maxi(EconomyBalance.WAY_NAME_HOMES, ceili(float(housed) * EconomyBalance.WAY_NAME_SHARE))
		var count: int = clampi(int(points.get(way, 0)) + (1 if shared else -1), 0, EconomyBalance.WAY_NAME_MOST)
		if count > 0:
			points[way] = count
		else:
			points.erase(way)
	state["points"] = points
	var held: String = get_known_as(city)
	var best: String = held if points.has(held) else ""
	for way: String in points:
		if int(points[way]) >= EconomyBalance.WAY_NAMED and int(points[way]) > int(points.get(best, 0)):
			best = way
	if best == held:
		return
	var before: String = get_title(city)
	state["name"] = best
	state["since"] = city.construction.day
	if best == "":
		city.settlement.record("way_lost_%d" % city.construction.day, "Fewer now spoke of %s" % before)
		return
	city.settlement.record("way_%d" % city.construction.day, "Travellers began to speak of %s, for %s" % [get_title(city), EconomyBalance.WAY_PHRASES[best]])
	for household: Household in HomeNeeds.get_housed(city):
		if get_way(city, household) == best:
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)

# Who sets out for the town: a name draws families who live so (HouseholdMigration.receive newcomers' values).
static func get_drawn(city: City, counts: Dictionary) -> Dictionary:
	if not is_on(city) or get_known_as(city) == "":
		return counts
	var drawn: Dictionary = counts.duplicate()
	for value: String in EconomyBalance.WAY_TEACHES[get_known_as(city)]:
		drawn[value] = int(drawn.get(value, 0)) * EconomyBalance.WAY_DRAWS + EconomyBalance.WAY_DRAWS
	return drawn

# What the town is known for fetches more elsewhere (NationTrade.get_price).
static func get_renown(city: City, good: String) -> float:
	return EconomyBalance.WAY_RENOWN if is_on(city) and get_known_as(city) != "" and get_need_of(good) == get_known_as(city) else 1.0

# --- For the player -----------------------------------------------------------------------------------------

static func describe_home(city: City, household: Household) -> String:
	if not is_on(city):
		return ""
	var wants: Array = get_wants(household).map(func(need: String) -> String: return "%s%s" % [str(HomeNeeds.NAMES[need]).to_lower(), "" if HomeNeeds.has(city, household, need) else " (without)"])
	var way: String = get_way(city, household)
	return "Way of life: %s.%s" % [EconomyBalance.WAY_PHRASES[way] if way != "" else "none yet", "" if wants.is_empty() else " Cares most for %s." % " and ".join(wants)]

static func get_card(city: City) -> Dictionary:
	if not is_on(city):
		return {}
	var counts: Dictionary = count_ways(city)
	var lines: Array = []
	if get_known_as(city) != "":
		lines.append("The town is known as %s, for %s." % [get_title(city), EconomyBalance.WAY_PHRASES[get_known_as(city)]])
	var ways: Array = counts.keys()
	ways.sort_custom(func(a: String, b: String) -> bool: return int(counts[a]) > int(counts[b]) or (int(counts[a]) == int(counts[b]) and a < b))
	for way: String in ways.slice(0, 4):
		lines.append("%d home%s: %s." % [int(counts[way]), "" if int(counts[way]) == 1 else "s", EconomyBalance.WAY_PHRASES[way]])
	if ways.is_empty():
		lines.append("No home has lived one way long enough to be known for it.")
	var ill: int = count_ill(city)
	if ill > 0:
		lines.append("Fever is about: %d home%s ill. Soap and buckets keep it down." % [ill, " is" if ill == 1 else "s are"])
	var honoured: String = get_honoured(city)
	var wait: int = get_honour_wait(city)
	var buttons: Array = []
	if wait > 0:
		lines.append("The town honours %s. It can turn to something else in %d days." % [EconomyBalance.WAY_PHRASES.get(honoured, "nothing above the rest"), wait])
	else:
		lines.append("What should the town honour?" if honoured == "" else "The town honours %s." % EconomyBalance.WAY_PHRASES[honoured])
		for what: String in get_choices():
			var glad: int = city.households.filter(func(h: Household) -> bool: return get_view(h, what) > 0).size()
			var against: int = city.households.filter(func(h: Household) -> bool: return get_view(h, what) < 0).size()
			buttons.append({"text": "%s: %d glad, %d against" % [HomeNeeds.NAMES.get(what, "Plain living"), glad, against], "toggle": true, "active": honoured == what, "action": {"action": "train", "honour": "" if honoured == what else what}})
	return {"kind": "card", "title": "How this town lives", "tag": "" if get_known_as(city) == "" else get_title(city), "lines": lines, "buttons": buttons, "columns": 1, "muted": ["Families slowly become what they live. What the town honours, it makes more of, and more families take up. Plain living frees hands from making things for homes."]}
