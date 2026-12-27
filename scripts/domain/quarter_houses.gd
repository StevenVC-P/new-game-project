class_name QuarterHouses
extends RefCounted

# Families of note in a city (docs/CITY_QUARTERS.md, Families of note; owner's suggestion, 2026-12-26). The quarters keep
# their families as counts, and this is how a few of them still have names:
#
# - Kin. A family that leaves the old town keeps its line. Each quarter counts the homes there of the lines the town
#   knows, and they thrive and die out with their quarter, so a founder's name can come to be a hundred homes.
# - Voices. Now and then one family of a quarter comes to stand for it: one grown rich where its trade pays, or one its
#   neighbours trust where it doesn't. It takes a house in the old town and lives there as any family the player knows,
#   with its own work, beliefs and petitions. Its riches are taken from what its neighbours at the same trade hold, so
#   nothing is made up, and it brings their view of the player with it. With no house empty the rich buy one, from a
#   family with little to keep it there; the trusted wait.
# - A quarter listens to its voice: how that family feels about the player pulls on how all of them do. It gets no
#   other help. One that comes down in the world, or leaves, speaks for nobody.
#
# Kept in City.quarters: "kin" ({line: {quarter id: homes}}) and "voices" ({quarter id: {"household", "since", "how"}}).

const RICH: String = "rich"
const TRUSTED: String = "trusted"

static func get_table(city: City, part: String) -> Dictionary:
	return city.quarters.get(part, {})

static func own_table(city: City, part: String) -> Dictionary:
	if not city.quarters.has(part):
		city.quarters[part] = {}
	return city.quarters[part]

# --- Kin ------------------------------------------------------------------------------------------------

# A family is about to be counted in a quarter. Its line is remembered there if others of it live in the town.
static func note_kin(city: City, household: Household, quarter: Dictionary) -> void:
	var line: int = city.get_lineage_origin_id(household)
	if not get_table(city, "kin").has(str(line)) and city.get_lineage_household_count(line) < 2 and not GreatFamilies.get_known(city).has(line):
		return
	add_kin(city, line, int(quarter["id"]), 1)

static func add_kin(city: City, line: int, quarter_id: int, count: int) -> void:
	var kin: Dictionary = own_table(city, "kin")
	var homes: Dictionary = kin.get(str(line), {})
	homes[str(quarter_id)] = maxi(0, int(homes.get(str(quarter_id), 0)) + count)
	if int(homes[str(quarter_id)]) == 0:
		homes.erase(str(quarter_id))
	kin[str(line)] = homes
	if homes.is_empty():
		kin.erase(str(line))

static func count_kin(city: City, line: int) -> int:
	return (get_table(city, "kin").get(str(line), {}) as Dictionary).values().reduce(func(sum: int, homes: int) -> int: return sum + homes, 0)

# A line's homes in a quarter go the way of the quarter, each with its own luck.
static func live_kin(city: City, quarter: Dictionary, before: int, rng: RandomNumberGenerator) -> void:
	var now: int = int(TownQuarters.count_quarter(quarter)["families"])
	if before <= 0:
		return
	var change: float = float(now) / float(before) - 1.0
	var id: String = str(quarter["id"])
	for line: String in get_table(city, "kin").keys():
		var homes: int = int((get_table(city, "kin")[line] as Dictionary).get(id, 0))
		if homes == 0:
			continue
		var more: int = TownQuarters.draw(rng, homes, clampf(EconomyBalance.QUARTER_KIN_TURN + maxf(0.0, change), 0.0, 1.0))
		var fewer: int = TownQuarters.draw(rng, homes, clampf(EconomyBalance.QUARTER_KIN_TURN - minf(0.0, change), 0.0, 1.0))
		add_kin(city, int(line), int(id), mini(more - fewer, now - homes))

# --- Voices ---------------------------------------------------------------------------------------------

static func get_voice(city: City, quarter: Dictionary) -> Household:
	var voice: Dictionary = get_table(city, "voices").get(str(quarter["id"]), {})
	return null if voice.is_empty() else city.get_household_by_id(int(voice["household"]))

# The quarter a family stands for, {} for none.
static func get_spoken_for(city: City, household: Household) -> Dictionary:
	if household == null:
		return {}
	for id: String in get_table(city, "voices"):
		if int(get_table(city, "voices")[id]["household"]) == household.id:
			return TownQuarters.get_quarter(city, int(id))
	return {}

static func is_voice_line(city: City, line: int) -> bool:
	return get_table(city, "voices").values().any(func(voice: Dictionary) -> bool:
		var household: Household = city.get_household_by_id(int(voice["household"]))
		return household != null and city.get_lineage_origin_id(household) == line)

# The last thing a month does. Returns the people who moved to the old town, whom the month has to account for.
static func advance_month(city: City, month: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), month, "quarter houses"])
	var moved: int = 0
	for quarter: Dictionary in TownQuarters.get_list(city):
		var voice: Household = get_voice(city, quarter)
		if voice != null and has_fallen(city, quarter, voice):
			city.settlement.record("fallen_%d" % voice.id, "%s came down in the world, and %s no longer looked to them" % [FamilyNames.get_full(city, voice), quarter["name"]])
			voice = null
		if voice != null:
			follow(quarter, voice)
			continue
		own_table(city, "voices").erase(str(quarter["id"]))
		if int(TownQuarters.count_quarter(quarter)["families"]) >= EconomyBalance.QUARTER_VOICE_FAMILIES and rng.randf() < EconomyBalance.QUARTER_VOICE_CHANCE:
			moved += raise(city, quarter, rng)
	return moved

# A voice gets no protection: destitute a year after it rose, it is one family among the rest, and may have to move out.
static func has_fallen(city: City, quarter: Dictionary, voice: Household) -> bool:
	var since: int = int(get_table(city, "voices")[str(quarter["id"])]["since"])
	return city.construction.day - since >= Calendar.DAYS_PER_YEAR and voice.ladder_rung == 0 and voice.hardship_points > 0

# Neighbours take their view of the player from the family they look to.
static func follow(quarter: Dictionary, voice: Household) -> void:
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		cohort["trust"] = lerpf(float(cohort["trust"]), float(voice.trust) * float(TownQuarters.count_families(cohort)), EconomyBalance.QUARTER_VOICE_PULL)

# Where a quarter's family of note comes from: a trade that keeps its homes well makes one rich, and where none does,
# the largest part of its people put one of their own forward.
static func choose(quarter: Dictionary, rng: RandomNumberGenerator) -> Array:
	var well: Dictionary = {}
	var all: Dictionary = {}
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var families: int = TownQuarters.count_families(cohort)
		if families < 2:
			continue
		all[livelihood] = float(families)
		var rung: float = float(cohort["rung"]) / float(families)
		if rung >= 1.0 and int(cohort["hungry"]) == 0:
			well[livelihood] = float(families) * rung
	if all.is_empty():
		return []
	var from: Dictionary = QuarterLife.deal_out(rng, 1, all if well.is_empty() else well)
	return [] if from.is_empty() else [from.keys()[0], TRUSTED if well.is_empty() else RICH]

static func raise(city: City, quarter: Dictionary, rng: RandomNumberGenerator) -> int:
	var chosen: Array = choose(quarter, rng)
	if chosen.is_empty():
		return 0
	var house: int = city.find_empty_house_building_id()
	var seller: Household = null
	if house < 0 and chosen[1] == RICH:
		seller = find_seller(city)
	if house < 0 and seller == null:
		return 0
	var livelihood: String = chosen[0]
	var cohort: Dictionary = quarter["cohorts"][livelihood]
	var families: int = TownQuarters.count_families(cohort)
	var line: int = choose_line(city, quarter, rng)
	var household: Household = TownQuarters.unfold(city, quarter, livelihood, rng, 2 if int(cohort["stages"][2][TownQuarters.FAMILIES]) > 0 else -1)
	if household == null:
		return 0
	if line >= 0:
		household.origin_household_id = line
		add_kin(city, line, int(quarter["id"]), -1)
	if chosen[1] == RICH:
		take_riches(city, household, cohort, families)
	var gone: int = 0
	if seller != null:
		house = seller.residence_building_id
		pay(household, seller)
		gone = seller.total_population
		TownQuarters.fold(city, seller, quarter)
	household.move_to_house(house)
	own_table(city, "voices")[str(quarter["id"])] = {"household": household.id, "since": city.construction.day, "how": chosen[1]}
	city.settlement.record("risen_%d" % household.id, "%s of %s, %s, took a house in the old town" % [FamilyNames.get_full(city, household), quarter["name"], "grown rich by %s" % TownQuarters.NAMES[livelihood] if chosen[1] == RICH else "whom their neighbours had come to trust"])
	return household.total_population - gone

# Whoever would be next to leave a crowded old town, and has a house to sell.
static func find_seller(city: City) -> Household:
	for mover: Array in TownQuarters.get_movers(city):
		if (mover[2] as Household).residence_building_id >= 0:
			return mover[2]
	return null

static func pay(buyer: Household, seller: Household) -> void:
	var food: float = buyer.larder * EconomyBalance.QUARTER_HOUSE_PRICE
	buyer.larder -= food
	seller.larder += food
	for good: String in QuarterLife.BOUGHT:
		var amount: int = floori(TownLedger.get_share(buyer, good) * EconomyBalance.QUARTER_HOUSE_PRICE)
		if good != "food" and amount > 0:
			TownLedger.set_share(buyer, good, TownLedger.get_share(buyer, good) - amount)
			TownLedger.set_share(seller, good, TownLedger.get_share(seller, good) + amount)

# A name the town already knows opens doors, so more of the risen are of an old line than their number alone would give.
static func choose_line(city: City, quarter: Dictionary, rng: RandomNumberGenerator) -> int:
	var roll: float = rng.randf() * float(maxi(1, int(TownQuarters.count_quarter(quarter)["families"])))
	for line: String in get_table(city, "kin"):
		roll -= float((get_table(city, "kin")[line] as Dictionary).get(str(quarter["id"]), 0)) * EconomyBalance.QUARTER_KIN_NAME
		if roll < 0.0:
			return int(line)
	return -1

# It holds many times what a family of its trade does, and what it holds the others don't.
static func take_riches(city: City, household: Household, cohort: Dictionary, families: int) -> void:
	for good: String in QuarterLife.BOUGHT:
		var held: float = TownQuarters.get_goods(cohort, good)
		var amount: float = minf(held / float(maxi(1, families - 1)) * (EconomyBalance.QUARTER_RICHES * TownLaws.get_factor(city, "riches") - 1.0), held * EconomyBalance.QUARTER_RICHES_MOST)
		if good != "food":
			amount = floorf(amount)
		if amount <= 0.0:
			continue
		TownQuarters.add_goods(cohort, good, -amount)
		if good == "food":
			household.larder += amount
			continue
		city.add_resource(good, int(amount), "from the quarters")
		TownLedger.set_share(household, good, TownLedger.get_share(household, good) + int(amount))

# --- What the player reads -------------------------------------------------------------------------------

# "Speaks for Waterside: 1,240 families there look to them." "" for a family that stands for nobody.
static func describe(city: City, household: Household) -> String:
	var quarter: Dictionary = get_spoken_for(city, household)
	if quarter.is_empty():
		return ""
	return "Speaks for %s: %d families there look to them, and come to feel about you as they do." % [quarter["name"], int(TownQuarters.count_quarter(quarter)["families"])]

static func describe_voice(city: City, quarter: Dictionary) -> String:
	var voice: Household = get_voice(city, quarter)
	if voice == null:
		return ""
	var feeling: String = "trust you" if voice.trust > 0 else ("resent you" if voice.trust < 0 else "have no fixed view of you")
	return "They look to %s, who live in the old town and %s." % [FamilyNames.get_full(city, voice), feeling]
