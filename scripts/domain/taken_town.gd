class_name TakenTown
extends RefCounted

# A town of the wide world taken under the player's hand (docs/LIVING_WORLD.md): one on land the player's nation has won,
# settled or inherited. Until then it is a record WorldTowns keeps. Taking it makes it a lived town whose people are
# exactly the record's: all of them are put into quarters first, by their work, their age and what their peoples believe,
# and the families of the old town then step out of the quarters one at a time (TownQuarters.unfold), so no one is made up.
# From then on the record follows the town (WorldTowns.live_year), and the world trades and fights around it as before.
#
# In the town's City.product_lines["lived"]: {"id" of the settlement, "won" (how it came), "people": {year: how many}}.
# In the seat's City.defense.front["held"]: [{"id", "name", "people", "food", "craft", "counts", "folk", "port", "how"}],
# the towns on the nation's land that it doesn't live in, as each year begins (TownFront.turn).

const KEY: String = "lived"
const HELD: String = "held"
const OFFER: String = "town_offer"
const OFFERED: String = "towns_offered"
# How a town came to the nation.
const WON: String = "war"
const PEACEFUL: String = "peaceful"

# Families of each stage of life among a hundred, and the young, older and grown children of ten such families.
const AGES: Array[int] = [8, 22, 33, 25, 12]
const CHILDREN: Array[Array] = [[1, 0, 0], [12, 1, 0], [10, 10, 1], [2, 8, 8], [0, 0, 1]]
const CALLING_OF: Dictionary = {"fields": "farm", "water": "fisher", "herds": "herder", "woods": "woodcutter", "tools": "toolmaker", "cloth": "weaver", "stone": "quarry", "crafts": "joiner"}
# What the families of the old town do, in the order they are given homes.
const OLD_TOWN: Array[String] = ["fields", "woods", "fields", "tools", "fields", "herds", "fields", "cloth", "fields", "crafts", "fields", "water", "fields", "woods", "fields", "stone", "fields", "tools", "fields", "herds", "fields", "crafts", "fields", "cloth"]

# --- What the nation holds ------------------------------------------------------------------------------------------

# As the year begins (TownFront.turn), for the seat of a nation of the player's own.
static func note_held(city: City, world: WorldMapData, state: Dictionary, lived: Array[int]) -> void:
	var held: Array = []
	var own: int = int(city.nation.get("id", -1))
	for id: int in state.get("towns", {}):
		var town: Dictionary = state["towns"][id]
		if state["owners"][int(town["region"])] != own or int(town["empty"]) >= 0 or lived.has(id):
			continue
		held.append(describe_place(world, town, id, get_how(state, int(town["region"]), own)))
	held.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["people"]) > int(b["people"]))
	city.defense.front[HELD] = held
	offer_one(city)

static func describe_place(world: WorldMapData, town: Dictionary, id: int, how: String) -> Dictionary:
	return {"id": id, "name": town["name"], "people": maxi(1, roundi(town["people"])), "food": town["food"], "craft": town["craft"], "folk": (town["folk"] as Dictionary).duplicate(), "counts": WorldPeoples.mix(world, town["folk"]), "port": town["port"], "woods": float(town.get(FarLand.WOODS, -1.0)), "how": how}

# Once a year, the biggest town not yet spoken of is put to the player on the first page. The rest wait on the nation's.
static func offer_one(city: City) -> void:
	var front: Dictionary = city.defense.front
	front.erase(OFFER)
	var spoken: Array = front.get_or_add(OFFERED, [])
	for place: Dictionary in get_held(city):
		if not spoken.has(int(place["id"])) and get_why_not(city, int(place["id"]), int(front.get("towns_lived", 1))) == "":
			front[OFFER] = int(place["id"])
			spoken.append(int(place["id"]))
			return

# By war if the last time its land changed hands was one.
static func get_how(state: Dictionary, region: int, own: int) -> String:
	for index: int in range((state["log"] as Array).size() - 1, -1, -1):
		var entry: Dictionary = state["log"][index]
		if int(entry["region"]) == region and int(entry["by"]) == own:
			return WON if entry["kind"] == "war" else PEACEFUL
	return PEACEFUL

static func get_held(city: City) -> Array:
	return city.defense.front.get(HELD, [])

static func get_place(city: City, id: int) -> Dictionary:
	for place: Dictionary in get_held(city):
		if int(place["id"]) == id:
			return place
	return {}

static func is_lived(city: City) -> bool:
	return city.product_lines.has(KEY)

static func get_id(city: City) -> int:
	return int((city.product_lines.get(KEY, {}) as Dictionary).get("id", -1))

# How many live there now, for the world's own record.
static func note_people(city: City, year: int) -> void:
	if is_lived(city):
		city.product_lines[KEY]["people"][year] = TownQuarters.get_town_people(city)

# --- Taking it ------------------------------------------------------------------------------------------------------

static func get_why_not(seat: City, id: int, lived: int) -> String:
	if get_place(seat, id).is_empty():
		return "It isn't on your land."
	for part: Dictionary in seat.defense.front.get(TownFront.LEFT, []):
		if int(part.get("id", -1)) == id and bool(part["broke_away"]) and int(seat.defense.front["year"]) < int(part["until"]) + EconomyBalance.TAKEN_REMEMBERS:
			return "It threw off your hand in year %d, and won't have it back yet." % (int(part["until"]) + 1)
	if lived >= EconomyBalance.TAKEN_TOWNS_MOST:
		return "You already have %d towns under your own eye, and can't watch over another." % lived
	return ""

# Its people and their town, at this tile. {} of the site leaves it without a map (tests). place["past"] is what befell it
# (TownScars), which it goes on showing.
static func make(seat: City, place: Dictionary, tile: Vector2, seed_value: int, site: Dictionary, year: int) -> City:
	var town: City = raise(seat, place, tile, seed_value, site)
	town.product_lines[KEY] = {"id": int(place["id"]), "won": place["how"], "people": {year: TownQuarters.get_town_people(town)}}
	town.settlement.record("taken", "%s, a town of %d people, %s %s" % [town.name, int(place["people"]), "fell to" if place["how"] == WON else "came to", seat.nation.get("name", seat.name)])
	TownCharter.hold_already(town)
	town.resources["food_consumption_rate"] = town.get_food_consumption_for_population(town.get_total_population())
	town.recalculate_household_succession_pressures()
	town.update_shelter_counts()
	town.update_worker_counts()
	Realm.join(town, seat)
	if place["how"] == WON:
		town.realm["bond"] = EconomyBalance.TAKEN_BOND
	# Its own people put forward whoever is best at their work, until the town knows whom it thinks well of.
	var able: Array[Household] = town.households.filter(func(h: Household) -> bool: return h.working_adults > 0)
	able.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id if is_equal_approx(get_mastery(a), get_mastery(b)) else get_mastery(a) > get_mastery(b))
	if not able.is_empty():
		TownSteward.appoint(town, able[0])
	return town

# The town as it stands, its people in their homes: what the player takes, or only looks round (TownVisit).
static func raise(seat: City, place: Dictionary, tile: Vector2, seed_value: int, site: Dictionary) -> City:
	var town: City = DaughterTown.make_town(seat, place["name"], tile, seed_value)
	if site.has("map"):
		town.local_map = site["map"]
		town.site_profile = site["profile"]
		town.global_site = site["global"]
		FarLand.thin(town, float(place.get(FarLand.WOODS, -1.0)))
	town.regional_value_counts = (place["counts"] as Dictionary).duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([seed_value, place["id"], "taken"])
	set_stage(town, int(place["people"]))
	TownQuarters.turn_on(town)
	settle_quarters(town, place, rng)
	open_old_town(town, rng)
	TownScars.note(town, place.get("past", []))
	TownScars.mark_old_town(town)
	return town

static func get_mastery(household: Household) -> float:
	return household.proficiency.values().reduce(func(most: float, skill: Variant) -> float: return maxf(most, float(skill)), 0.0)

# An old town is called what it is, not a camp.
static func set_stage(town: City, people: int) -> void:
	var stage: int = SettlementStage.VILLAGE
	for size: int in SettlementStage.SIZES:
		stage = size if people >= int(SettlementStage.SIZES[size]) else stage
	town.settlement.stage = stage
	while town.settlement.stage_days.size() <= stage:
		town.settlement.stage_days.append(0)

# --- Its people -----------------------------------------------------------------------------------------------------

# Families by livelihood, of `families`: more in the workshops where its trades have come further.
static func share_out(families: int, place: Dictionary) -> Dictionary:
	var craft: float = clampf(place["craft"], 0.0, 1.0)
	var parts: Dictionary = {"fields": 0.62 - 0.3 * craft, "water": 0.1 if place["port"] else 0.0, "herds": 0.08, "woods": 0.08, "tools": 0.04 + 0.06 * craft, "cloth": 0.05 + 0.08 * craft, "stone": 0.03 + 0.03 * craft, "crafts": 0.05 + 0.13 * craft}
	var whole: float = parts.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0)
	var shares: Dictionary = {}
	var left: int = families
	for livelihood: String in parts:
		shares[livelihood] = int(float(families) * float(parts[livelihood]) / whole)
		left -= int(shares[livelihood])
	shares["fields"] = int(shares["fields"]) + left
	return shares

static func settle_quarters(town: City, place: Dictionary, rng: RandomNumberGenerator) -> void:
	var people: int = place["people"]
	var families: int = maxi(1, roundi(float(people) / EconomyBalance.TAKEN_FAMILY))
	var room: int = roundi(float(TownQuarters.get_room(town)) * EconomyBalance.QUARTER_FULL * 0.9)
	var many: int = maxi(1, ceili(float(families) / float(room)))
	var beliefs: Dictionary = sample_values(place["counts"], rng)
	var left: Dictionary = share_out(families, place)
	for index: int in many:
		var quarter: Dictionary = TownQuarters.add(town, TownQuarters.get_best_side(town))
		for livelihood: String in left:
			var here: int = ceili(float(left[livelihood]) / float(many - index))
			if here <= 0:
				continue
			left[livelihood] = int(left[livelihood]) - here
			fill(TownQuarters.get_cohort(quarter, livelihood), here, livelihood, place, beliefs)
		quarter["homes"] = int(TownQuarters.count_quarter(quarter)["families"])
	# To the last person.
	var short: int = people - TownQuarters.get_people(town)
	var cohorts: Array = QuarterLife.get_cohorts(town)
	while short != 0:
		var before: int = short
		for cohort: Dictionary in cohorts:
			short -= add_people(cohort, short)
			if short == 0:
				break
		if short == before:
			break
	for quarter: Dictionary in TownQuarters.get_list(town):
		quarter["homes"] = int(TownQuarters.count_quarter(quarter)["families"])

static func fill(cohort: Dictionary, families: int, livelihood: String, place: Dictionary, beliefs: Dictionary) -> void:
	var left: int = families
	for index: int in AGES.size():
		var here: int = left if index == AGES.size() - 1 else mini(left, roundi(float(families) * float(AGES[index]) / 100.0))
		left -= here
		cohort["stages"][index] = [here, here * int(CHILDREN[index][0]) / 10, here * int(CHILDREN[index][1]) / 10, here * int(CHILDREN[index][2]) / 10]
	var count: float = float(families)
	var fed: float = clampf(place["food"], 0.6, 1.3)
	cohort["callings"] = {CALLING_OF[livelihood]: families}
	cohort["origins"] = {TownOrigins.HERE: families}
	cohort["skill"] = count * (EconomyBalance.TAKEN_SKILL * (0.7 + float(place["craft"])))
	cohort["rung"] = count * clampf(0.5 + float(place["craft"]), 0.0, 2.0)
	cohort["trust"] = count * (-EconomyBalance.TAKEN_DISTRUST if place["how"] == WON else 0.0)
	for good: String in EconomyBalance.TAKEN_GOODS:
		cohort["goods"][good] = count * float(EconomyBalance.TAKEN_GOODS[good]) * (fed * fed if good == "food" else 1.0)
	for value: String in beliefs:
		var holders: int = roundi(count * float(beliefs[value]))
		if holders > 0:
			cohort["values"][value] = mini(families, holders)

# So many more people in a cohort, or fewer, as its families can bear. Returns how many it took of them.
static func add_people(cohort: Dictionary, wanted: int) -> int:
	var stage: Array = cohort["stages"][2]
	if int(stage[TownQuarters.FAMILIES]) == 0:
		stage = cohort["stages"].filter(func(one: Array) -> bool: return int(one[0]) > 0)[0] if TownQuarters.count_families(cohort) > 0 else stage
	if int(stage[TownQuarters.FAMILIES]) == 0:
		return 0
	if wanted > 0:
		var more: int = mini(wanted, int(stage[TownQuarters.FAMILIES]))
		stage[TownQuarters.YOUNG] = int(stage[TownQuarters.YOUNG]) + more
		return more
	var fewer: int = 0
	for column: int in [TownQuarters.YOUNG, TownQuarters.OLDER, TownQuarters.GROWN]:
		for one: Array in cohort["stages"]:
			var gone: int = mini(-wanted - fewer, int(one[column]))
			one[column] = int(one[column]) - gone
			fewer += gone
	return -fewer

# What part of its families hold each belief, from its peoples' own.
static func sample_values(counts: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var held: Dictionary = {}
	for index: int in EconomyBalance.TAKEN_SAMPLES:
		var profile: Dictionary = CultureValues.inherit_profile([], rng, counts)
		for category: String in profile:
			for value: String in profile[category]:
				held[value] = float(held.get(value, 0.0)) + 1.0 / float(EconomyBalance.TAKEN_SAMPLES)
	return held

# --- The old town ---------------------------------------------------------------------------------------------------

# The families at its heart, whom the player will know by name, step out of the quarters into homes and work.
static func open_old_town(town: City, rng: RandomNumberGenerator) -> void:
	HomeSites.ensure_starting_land(town)
	var families: int = clampi(TownQuarters.get_families(town) / 2, 1, EconomyBalance.QUARTER_CORE)
	for index: int in families:
		var livelihood: String = OLD_TOWN[index % OLD_TOWN.size()]
		var quarter: Dictionary = find_quarter(town, livelihood)
		if quarter.is_empty():
			livelihood = "fields"
			quarter = find_quarter(town, livelihood)
		if quarter.is_empty():
			continue
		var household: Household = TownQuarters.unfold(town, quarter, livelihood, rng)
		if household == null:
			continue
		quarter["homes"] = maxi(0, int(quarter["homes"]) - 1)
		stand(town, Building.BUILDING_HOUSE, TownPetitions.find_home_site(town), household)
		var work: String = CALLING_OF[livelihood]
		if EconomyBalance.PRODUCTION.has(work):
			stand(town, work, FamilyInitiative.choose_site(town, household, work), household)
	for work: String in EconomyBalance.TAKEN_COMMONS:
		stand(town, work, TownPetitions.find_site(town, work))
	for good: String in EconomyBalance.TAKEN_STORES:
		town.add_resource(good, int(EconomyBalance.TAKEN_STORES[good]), "the town's own store")

static func find_quarter(town: City, livelihood: String) -> Dictionary:
	for quarter: Dictionary in TownQuarters.get_list(town):
		if (quarter["cohorts"] as Dictionary).has(livelihood) and TownQuarters.count_families(quarter["cohorts"][livelihood]) > 0:
			return quarter
	return {}

static func stand(town: City, type: String, tile: Vector2i, household: Household = null) -> void:
	if tile.x < 0:
		return
	town.add_building(Building.new(-1, type, tile, town.construction.get_size(type)), household)

# --- For the player -------------------------------------------------------------------------------------------------

# For the first page: the town offered this year.
static func get_cards(city: City) -> Array[Dictionary]:
	var place: Dictionary = get_place(city, int(city.defense.front.get(OFFER, -1)))
	if place.is_empty():
		return []
	var lines: Array = ["%s people live there. %s" % [format_people(int(place["people"])), "It was taken in war, and hasn't forgiven it." if place["how"] == WON else "It came to you without a fight."], "Take it under your hand and its people answer to you as this town's do. Leave it and it runs itself; it can still be taken later, from the nation's page."]
	return [{"priority": 58, "title": "%s is yours" % place["name"], "lines": lines, "buttons": [{"text": "Take it under your hand", "action": {"action": "take_town", "id": int(place["id"])}}, {"text": "Leave it to itself", "action": {"action": "take_town", "id": int(place["id"]), "leave": true}}]}]

# On its own page. {"action": "let_town_go"}: asked twice, for the families the player knows here go with it (main.let_town_go).
static func get_own_blocks(city: City) -> Array:
	if not is_lived(city):
		return []
	var known: Dictionary = city.product_lines[KEY]
	var years: Array = (known["people"] as Dictionary).keys()
	years.sort()
	var lines: Array = ["%s lived here when you took it in hand, in year %d. Now there are %s." % [format_people(int(known["people"][years[0]])), int(years[0]) + 1, format_people(TownQuarters.get_town_people(city))]]
	var buttons: Array = [{"text": "Let it run itself", "action": {"action": "let_town_go"}}]
	if bool(known.get("letting", false)):
		lines.append("It would stay in your nation and rule itself. You would no longer see its families, and it would owe you nothing. You could take it in hand again another year.")
		buttons = [{"text": "Let it go", "action": {"action": "let_town_go", "sure": true}}, {"text": "Keep it", "action": {"action": "let_town_go", "keep": true}}]
	return [{"kind": "card", "title": "A town older than your rule", "lines": lines, "buttons": buttons, "columns": 1}]

# The nation's page of its seat. {"action": "take_town", "id"} (main.take_town).
static func get_blocks(city: City) -> Array:
	var held: Array = get_held(city)
	var lived: int = int(city.defense.front.get("towns_lived", 1))
	if held.is_empty() or not OwnNation.is_ruled(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "Towns on your land"}]
	for place: Dictionary in held.slice(0, 6):
		var why: String = get_why_not(city, int(place["id"]), lived)
		var lines: Array = ["About %s people. %s" % [format_people(int(place["people"])), "It eats well." if float(place["food"]) >= 1.0 else "It is short of food."]]
		lines.append("Its elders keep it, and it pays what your land pays. Take it under your own hand and its people, their work and their troubles are yours to answer for.")
		if place["how"] == WON:
			lines.append("It was taken in war, and hasn't forgiven it.")
		if why != "":
			lines.append(why)
		blocks.append({"kind": "card", "title": place["name"], "lines": lines, "buttons": [] if why != "" else [{"text": "Take it under your hand", "action": {"action": "take_town", "id": int(place["id"])}}], "columns": 1})
	return blocks

static func format_people(people: int) -> String:
	return str(people) if people < 1000 else "%s,%03d" % [format_people(people / 1000), people % 1000]
