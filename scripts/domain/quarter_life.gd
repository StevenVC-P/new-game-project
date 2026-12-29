class_name QuarterLife
extends RefCounted

# A month in the quarters (TownQuarters; docs/CITY_QUARTERS.md): families work, pay the town's part, deal with each other
# and with the core, eat, warm themselves, build, marry, bear children, change work, leave and arrive. Each cohort lives
# by its own stores and luck. Rates are the core's, so moving a family out of the core changes nothing but its address.
# Every draw comes from the town's seed and the month, so a loaded game goes on as the first would have.

const BOUGHT: Array[String] = ["food", "wood", "tools", "clothing", "stone_blocks", "wares"]
const COMFORTS: Array[String] = ["stone_blocks", "wares"]
const DURATIONS: Array[int] = [Household.NEWLYWED_MONTHS_TO_YOUNG_FAMILY, Household.YOUNG_FAMILY_MONTHS_TO_ESTABLISHED, Household.ESTABLISHED_MONTHS_TO_MATURE, Household.MATURE_MONTHS_TO_OLD_COUPLE]
const BIRTHS: Array[int] = [Household.BIRTH_CHANCE_NEWLYWED, Household.BIRTH_CHANCE_YOUNG_FAMILY, Household.BIRTH_CHANCE_ESTABLISHED_FAMILY, Household.BIRTH_CHANCE_MATURE_FAMILY]
const OLD: int = 4
const FED: float = 0.9

static func advance_month(city: City) -> void:
	if not TownQuarters.is_on(city):
		return
	finish(city)
	var month: int = int(city.resources.get("migration_month_index", 0))
	if month % 12 == 0:
		city.quarters["waiting"] = 0
	if not TownQuarters.is_open(city):
		return
	TownQuarters.leave_old_town(city)
	var tale: Dictionary = {"born": 0, "died": 0, "wed": 0, "came": 0, "families_came": 0, "left": 0, "families_left": 0, "moved": 0, "homes": 0, "made": {}, "used": {}, "spoiled": 0.0}
	var hauls: Dictionary = get_hauls(city)
	var laws: Dictionary = TownLaws.get_factors(city)
	laws["wares"] = float(laws["wares"]) * GreatWorks.get_factor(city, "wares")
	laws["learning"] = GreatWorks.get_factor(city, "learning")
	laws["work"] = float(laws["work"]) * CityBread.get_factor(city, "work")
	laws["heard"] = CitySay.get_mean_heard(city)
	laws["say"] = CitySay.is_on(city)
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			work(city, quarter, livelihood, hauls, tale, laws)
	CityBread.advance_month(city)
	var rows: Array = get_rows(city)
	deal(city, rows)
	TownStalls.hold(city, rows)
	trade_with_core(city)
	city.quarters["month"] = {"index": month, "next": 0, "hauls": hauls, "outlook": get_outlook(city, hauls), "tale": tale}

# The month's work and market fall on its first day; then its quarters live it a few a day, so a great city never stops
# the clock. What is left of the month waits in City.quarters["month"], and is saved with it.
static func advance_day(city: City) -> void:
	if not city.quarters.has("month"):
		return
	for index: int in ceili(float(TownQuarters.get_list(city).size()) / EconomyBalance.QUARTER_DAYS):
		advance_quarter(city)

static func finish(city: City) -> void:
	while city.quarters.has("month"):
		advance_quarter(city)

static func advance_quarter(city: City) -> void:
	var now: Dictionary = city.quarters.get("month", {})
	if now.is_empty():
		return
	var list: Array = TownQuarters.get_list(city)
	var index: int = int(now["next"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), int(now["index"]), index, "quarters"])
	var tale: Dictionary = now["tale"]
	if index >= list.size():
		move_out(city, rng)
		arrive(city, now["hauls"], now["outlook"], rng, tale)
		tale["risen"] = QuarterHouses.advance_month(city, int(now["index"]))
		city.quarters["last"] = tale
		city.quarters.erase("month")
		return
	var quarter: Dictionary = list[index]
	now["next"] = index + 1
	var before: int = int(TownQuarters.count_quarter(quarter)["families"])
	for livelihood: String in quarter["cohorts"]:
		live(city, quarter["cohorts"][livelihood], tale)
	raise_homes(city, quarter, rng, tale)
	for livelihood: String in quarter["cohorts"]:
		grow(quarter, quarter["cohorts"][livelihood], rng, tale)
		bury(quarter["cohorts"][livelihood], rng, tale)
		leave(quarter["cohorts"][livelihood], rng, tale)
	change_work(quarter, now["hauls"], now["outlook"], rng, tale, TownLaws.get_factor(city, "craft_moves"))
	QuarterTroubles.advance(city, quarter, rng, tale)
	QuarterHouses.live_kin(city, quarter, before, rng)

static func note(tale: Dictionary, table: String, good: String, amount: float) -> void:
	tale[table][good] = float((tale[table] as Dictionary).get(good, 0.0)) + amount

static func get_cohorts(city: City) -> Array:
	var all: Array = []
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			if TownQuarters.count_families(quarter["cohorts"][livelihood]) > 0:
				all.append(quarter["cohorts"][livelihood])
	return all

# --- Work -------------------------------------------------------------------------------------------

static func get_workers(cohort: Dictionary) -> float:
	return maxf(0.0, float(TownQuarters.count_families(cohort)) - float(cohort["lost"]) * 0.5) * EconomyBalance.QUARTER_AT_WORK

# What is left of a load from each side and kind of ground once it is home: the more families work a side, the further
# out the last of them go.
static func get_hauls(city: City) -> Dictionary:
	var at_work: Dictionary = {}
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			if EconomyBalance.QUARTER_GROUND.has(livelihood):
				var key: String = "%s_%s" % [quarter["side"], livelihood]
				at_work[key] = float(at_work.get(key, 0.0)) + get_workers(quarter["cohorts"][livelihood])
	var hauls: Dictionary = {}
	for side: String in TownQuarters.SIDES:
		var ground: Dictionary = TownQuarters.get_ground(city, side)
		# A bridge opens the far bank.
		ground["fields"] = float(ground["fields"]) * GreatWorks.get_factor(city, "ground", side)
		for livelihood: String in EconomyBalance.QUARTER_GROUND:
			hauls["%s_%s" % [side, livelihood]] = get_haul(float(ground[livelihood]), livelihood, float(at_work.get("%s_%s" % [side, livelihood], 0.0)), ground["river"], GreatWorks.get_factor(city, "haul", side))
	return hauls

static func get_haul(part: float, livelihood: String, workers: float, by_water: bool, eased: float = 1.0) -> float:
	if part <= 0.005:
		return 0.0
	# A side is a quarter circle; the families working it fill it outward from the town.
	var reach: float = sqrt(4.0 * workers / (PI * part * float(EconomyBalance.QUARTER_GROUND[livelihood])))
	var lost: float = reach * 2.0 / 3.0 * (EconomyBalance.QUARTER_HAUL_WATER if by_water else EconomyBalance.QUARTER_HAUL_CART) * eased
	return 1.0 - minf(lost, EconomyBalance.QUARTER_HAUL_MOST)

static func get_haul_for(quarter: Dictionary, livelihood: String, hauls: Dictionary) -> float:
	return float(hauls.get("%s_%s" % [quarter["side"], livelihood], 1.0))

static func get_price(city: City, good: String) -> float:
	return float((city.quarters["prices"] as Dictionary).get(good, EconomyBalance.QUARTER_WORTH.get(good, 1.0)))

# What each good looks like being worth to its makers: its price, leaning on what the town will need of it in an ordinary
# year against what the hands now at it can make. A family changing its work asks who else is at it, not only what was
# paid last month, or every glut would end in a famine.
static func get_outlook(city: City, hauls: Dictionary) -> Dictionary:
	var made: Dictionary = {}
	var needed: Dictionary = {}
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var good: String = EconomyBalance.QUARTER_MAKES[livelihood]
			made[good] = float(made.get(good, 0.0)) + get_workers(cohort) * float(EconomyBalance.QUARTER_YIELD[livelihood]) / 12.0 * get_haul_for(quarter, livelihood, hauls)
			for bought: String in BOUGHT:
				needed[bought] = float(needed.get(bought, 0.0)) + get_wanted(city, cohort, bought, get_wood_for_work(quarter["cohorts"], livelihood)) / maxf(0.01, float(EconomyBalance.QUARTER_HOLDS_MONTHS[bought]))
	var outlook: Dictionary = {}
	for good: String in BOUGHT:
		var worth: float = float(EconomyBalance.QUARTER_WORTH[good])
		var lack: float = (float(needed.get(good, 0.0)) * 1.1 + 0.1) / (float(made.get(good, 0.0)) + 0.1)
		outlook[good] = worth * clampf(pow(lack, EconomyBalance.QUARTER_OUTLOOK), 0.05, EconomyBalance.QUARTER_PRICE_RANGE) * sqrt(clampf(get_price(city, good) / worth, 0.5, 2.0))
	# Bread held cheap by law is held cheap for whoever thinks of growing it.
	var limit: float = TownLaws.get_bread_limit(city)
	if limit > 0.0:
		outlook["food"] = minf(float(outlook["food"]), float(EconomyBalance.QUARTER_WORTH["food"]) * limit)
	return outlook

# What a family at a livelihood here would clear in a month, in food.
static func get_prospect(outlook: Dictionary, quarter: Dictionary, livelihood: String, hauls: Dictionary) -> float:
	var worth: float = float(outlook[EconomyBalance.QUARTER_MAKES[livelihood]]) - float(EconomyBalance.QUARTER_WOOD_USED.get(livelihood, 0.0)) * float(outlook["wood"])
	return maxf(0.0, float(EconomyBalance.QUARTER_YIELD[livelihood]) / 12.0 * EconomyBalance.QUARTER_AT_WORK * get_haul_for(quarter, livelihood, hauls) * worth)

static func work(city: City, quarter: Dictionary, livelihood: String, hauls: Dictionary, tale: Dictionary, laws: Dictionary = {}) -> void:
	var cohort: Dictionary = quarter["cohorts"][livelihood]
	var families: int = TownQuarters.count_families(cohort)
	if families == 0:
		return
	var skill: float = clampf(float(cohort["skill"]) / float(families), 0.0, 1.0)
	var made: float = get_workers(cohort) * float(EconomyBalance.QUARTER_YIELD[livelihood]) / 12.0 * get_haul_for(quarter, livelihood, hauls) * (0.9 + 0.2 * skill)
	if TownWeather.is_on(city) and livelihood == "fields":
		made *= TownWeather.get_crop_factor(city, false)
	# Work without a sound tool goes slower, and a hungry family works less.
	made *= 1.0 if TownQuarters.get_goods(cohort, "tools") > 0.0 or livelihood == "tools" else 0.7
	made *= 1.0 if int(cohort["hungry"]) == 0 else 0.8
	made *= CitySay.get_work_factor(cohort) if laws.get("say", false) else 1.0
	made *= float(laws.get("work", 1.0)) * (float(laws.get("cloth", 1.0)) if livelihood == "cloth" else float(laws.get("wares", 1.0)) if livelihood == "crafts" else 1.0)
	var wood_each: float = float(EconomyBalance.QUARTER_WOOD_USED.get(livelihood, 0.0))
	if wood_each > 0.0:
		made = minf(made, TownQuarters.get_goods(cohort, "wood") / wood_each)
		TownQuarters.add_goods(cohort, "wood", -made * wood_each)
		note(tale, "used", "wood", made * wood_each)
	var good: String = EconomyBalance.QUARTER_MAKES[livelihood]
	note(tale, "made", good, made)
	var dues: float = made * TownCompact.get_rate(city, good) * EconomyBalance.QUARTER_DUES
	if laws.get("say", false):
		dues = minf(made, dues * CitySay.get_dues_factor(city, quarter, livelihood, float(laws["heard"])) * (CityBread.get_factor(city, "dues") if good == "food" else 1.0))
	TownQuarters.add_goods(cohort, good, made - dues)
	city.quarters["chest"][good] = float((city.quarters["chest"] as Dictionary).get(good, 0.0)) + dues
	cohort["skill"] = float(cohort["skill"]) + (1.0 - skill) * 0.02 * float(laws.get("learning", 1.0)) * HouseInfluence.get_quarter_learning(city, livelihood) * float(families)
	cohort["income"] = lerpf(float(cohort["income"]), made * get_price(city, good) / float(families), 0.25)

# --- Dealing ----------------------------------------------------------------------------------------

# What a cohort uses of a good in a month.
static func get_use(city: City, cohort: Dictionary, good: String) -> float:
	var families: float = float(TownQuarters.count_families(cohort))
	match good:
		"food":
			return float(TownQuarters.count_people(cohort)) * float(Calendar.DAYS_PER_MONTH) / float(City.FOOD_PER_POPULATION_DIVISOR)
		"wood":
			return float(TownQuarters.count_people(cohort)) * EconomyBalance.FUEL_PER_PERSON_DAY * float(Calendar.DAYS_PER_MONTH) * get_cold(city)
		"tools":
			return families * EconomyBalance.QUARTER_TOOLS_WORN / 12.0
		"clothing":
			return families * EconomyBalance.QUARTER_CLOTH_WORN / 12.0
		"wares":
			return families * EconomyBalance.QUARTER_WARES_USED / 12.0
		"stone_blocks":
			# Hearths, footings and wells.
			return families * EconomyBalance.QUARTER_STONE_USED / 12.0
	return 0.0

static func get_cold(city: City) -> float:
	return TownFuel.get_coldness(city, city.get_season_index()) if TownFuel.is_on(city) else 0.0

# Stores are laid in for the year's middle cold, not this month's.
static func get_wanted(city: City, cohort: Dictionary, good: String, livelihood_wood: float) -> float:
	var use: float = get_use(city, cohort, good)
	if good == "wood":
		var cold: float = 0.0
		if TownFuel.is_on(city):
			for season: int in 4:
				cold += TownFuel.get_coldness(city, season) / 4.0
		use = float(TownQuarters.count_people(cohort)) * EconomyBalance.FUEL_PER_PERSON_DAY * float(Calendar.DAYS_PER_MONTH) * maxf(cold, get_cold(city)) + livelihood_wood
	return use * float(EconomyBalance.QUARTER_HOLDS_MONTHS[good])

static func get_wood_for_work(quarter_cohorts: Dictionary, livelihood: String) -> float:
	return get_workers(quarter_cohorts[livelihood]) * float(EconomyBalance.QUARTER_YIELD[livelihood]) / 12.0 * float(EconomyBalance.QUARTER_WOOD_USED.get(livelihood, 0.0))

# Everyone who comes to the quarters' market, what they would like to hold and what they may owe.
static func get_rows(city: City) -> Array:
	var rows: Array = []
	var lent: float = EconomyBalance.QUARTER_CREDIT_MONTHS * TownLaws.get_factor(city, "credit")
	for quarter: Dictionary in TownQuarters.get_list(city):
		if QuarterTroubles.is_shut(city, quarter):
			continue
		# Those with a home to raise under a law against thatch want stone for it.
		var homeless: float = maxf(0.0, 1.0 - float(quarter["homes"]) / maxf(1.0, float(TownQuarters.count_quarter(quarter)["families"])))
		var roofs: float = homeless * EconomyBalance.LAW_ROOF_STONE if TownLaws.has_law(city, "no_thatch") else 0.0
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			if TownQuarters.count_families(cohort) == 0:
				continue
			var wanted: Dictionary = {}
			for good: String in BOUGHT:
				wanted[good] = get_wanted(city, cohort, good, get_wood_for_work(quarter["cohorts"], livelihood))
			wanted["stone_blocks"] = float(wanted["stone_blocks"]) + roofs * TownQuarters.count_families(cohort)
			rows.append({"cohort": cohort, "wanted": wanted, "credit": get_use(city, cohort, "food") * lent})
	return rows

# One market for the quarters. Everyone sells what they hold beyond their own needs. A family pays from its purse and
# can owe for food, wood and tools, up to a limit, so what one buys another has sold. Comforts are for those in credit.
static func deal(city: City, rows: Array) -> void:
	for good: String in BOUGHT:
		# A price moves toward what the town's stores say: dear when families hold less than they'd like, cheap when more.
		var held: float = 0.1
		var liked: float = 0.1
		for row: Dictionary in rows:
			held += TownQuarters.get_goods(row["cohort"], good)
			liked += float(row["wanted"][good])
		var worth: float = float(EconomyBalance.QUARTER_WORTH[good])
		var fair: float = worth * clampf(liked / held, 1.0 / EconomyBalance.QUARTER_PRICE_RANGE, EconomyBalance.QUARTER_PRICE_RANGE)
		var now: float = get_price(city, good)
		city.quarters["prices"][good] = clampf(fair, now * (1.0 - EconomyBalance.QUARTER_PRICE_STEP), now * (1.0 + EconomyBalance.QUARTER_PRICE_STEP))
	# What is earned by selling in one round is spent in the next.
	for round_index: int in 4:
		for good: String in BOUGHT:
			var price: float = get_price(city, good)
			var allowed: float = worth_of(good) * TownLaws.get_bread_limit(city)
			if good != "food" or allowed <= 0.0 or price <= allowed:
				clear(rows, good, price)
				continue
			# Bread the law holds below its price: growers keep some back, and what a slack keeper lets by is sold at
			# the back door for more than it would have fetched in the open.
			var kept: float = TownLaws.get_kept_back(city, price, allowed)
			clear(rows, good, allowed, 1.0 - kept)
			clear(rows, good, price * 1.2, kept * (1.0 - TownLaws.get_bread_strength(city)))

static func worth_of(good: String) -> float:
	return float(EconomyBalance.QUARTER_WORTH.get(good, 1.0))

# How much of a good someone lacks and can pay for.
static func get_claim(row: Dictionary, good: String, price: float) -> float:
	var cohort: Dictionary = row["cohort"]
	var can: float = float(cohort["purse"]) * EconomyBalance.QUARTER_SPENDS if COMFORTS.has(good) else float(cohort["purse"]) + float(row["credit"]) * (EconomyBalance.QUARTER_FOOD_CREDIT if good == "food" else 1.0)
	return minf(maxf(0.0, float(row["wanted"][good]) - TownQuarters.get_goods(cohort, good)), maxf(0.0, can) / price)

# `part` is how much of what they could spare the sellers bring.
static func clear(rows: Array, good: String, price: float, part: float = 1.0) -> void:
	var offered: float = 0.0
	var asked: float = 0.0
	var claims: Array[float] = []
	for row: Dictionary in rows:
		var cohort: Dictionary = row["cohort"]
		var over: float = TownQuarters.get_goods(cohort, good) - float(row["wanted"][good])
		var claim: float = get_claim(row, good, price)
		claims.append(claim)
		offered += maxf(0.0, over) * part
		asked += claim
	var dealt: float = minf(offered, asked)
	if dealt <= 0.0001:
		return
	for index: int in rows.size():
		var cohort: Dictionary = rows[index]["cohort"]
		var over: float = maxf(0.0, TownQuarters.get_goods(cohort, good) - float(rows[index]["wanted"][good])) * part
		var change: float = claims[index] / asked * dealt - over / offered * dealt
		TownQuarters.add_goods(cohort, good, change)
		cohort["purse"] = float(cohort["purse"]) - change * price

# The old town and the quarters are one market. Its families barter for what they still want from the quarters, paying
# first with what the quarters are short of, then with food, then with whatever else they can spare; and the quarters buy
# with their spare food what they are still short of. A new quarter is a family or two at one or two trades, and could
# not live on what it makes.
static func trade_with_core(city: City) -> void:
	if not TownMarket.is_on(city) or city.households.is_empty():
		return
	var cohorts: Array = get_cohorts(city)
	var spare: Dictionary = {}
	var short: Dictionary = {}
	for good: String in BOUGHT:
		spare[good] = 0.0
		short[good] = 0.0
	for quarter: Dictionary in TownQuarters.get_list(city):
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			if TownQuarters.count_families(cohort) == 0:
				continue
			var wood: float = get_wood_for_work(quarter["cohorts"], livelihood)
			for good: String in BOUGHT:
				var held: float = TownQuarters.get_goods(cohort, good)
				spare[good] += maxf(0.0, held - get_use(city, cohort, good))
				# They lay by as much as they like to hold: winter's wood in summer.
				short[good] += maxf(0.0, get_wanted(city, cohort, good, wood) - held)
	for household: Household in city.households:
		var offers: Dictionary = TownMarket.get_offers(city, household)
		var food: int = int(TownMarket.get_food_budget(city, household))
		if food > 0:
			offers["food"] = food
		var wants: Dictionary = TownMarket.get_wants(city, household)
		var ways: Array = offers.keys()
		ways.sort_custom(func(a: String, b: String) -> bool: return rank_payment(a, short) < rank_payment(b, short))
		for good: String in SOLD_TO_CORE:
			var amount: int = int(minf(float(wants.get(good, 0)), float(spare[good])))
			if amount <= 0:
				continue
			var paid: Dictionary = {}
			var due: float = float(amount) * get_price(city, good)
			for other: String in ways:
				if due <= 0.0:
					break
				if other == good or int(wants.get(other, 0)) > 0 or int(offers[other]) <= 0:
					continue
				var each: float = get_worth_in_trade(city, other)
				var given: int = mini(int(offers[other]), int(ceil(due / maxf(0.01, each))))
				paid[other] = given
				due -= float(given) * each
			if due > 0.0:
				amount = int(float(amount) - due / get_price(city, good))
			if amount <= 0:
				continue
			swap(city, household, cohorts, good, amount, spare, paid)
			for other: String in paid:
				offers[other] = int(offers[other]) - int(paid[other])
				if short.has(other):
					short[other] = float(short[other]) - float(paid[other])
		for good: String in offers.keys():
			if good == "food" or float(short.get(good, 0.0)) < 1.0 or float(spare["food"]) < 1.0 or int(offers[good]) <= 0:
				continue
			var each: float = get_worth_in_trade(city, good)
			var bought: int = mini(mini(int(offers[good]), ceili(float(short[good]))), int(float(spare["food"]) / each))
			if bought <= 0:
				continue
			swap(city, household, cohorts, "food", mini(ceili(float(bought) * each), int(float(spare["food"]))), spare, {good: bought})
			short[good] = float(short[good]) - float(bought)
	feed_from_commons(city, cohorts)

const SOLD_TO_CORE: Array[String] = ["wood", "tools", "clothing", "stone_blocks"]

static func rank_payment(good: String, short: Dictionary) -> int:
	return 0 if float(short.get(good, 0.0)) >= 1.0 else 1 if good == "food" else 2

# What each side reckons a good at when they barter: the quarters' price for what they deal in, the old town's for the rest.
static func get_worth_in_trade(city: City, good: String) -> float:
	return maxf(0.01, get_price(city, good) if BOUGHT.has(good) else TownMarket.get_base_price(good))

# `amount` of a good goes from the quarters to a family of the old town, and what it paid comes back.
static func swap(city: City, household: Household, cohorts: Array, good: String, amount: int, spare: Dictionary, paid: Dictionary) -> void:
	for other: String in paid:
		TownLedger.set_share(household, other, TownLedger.get_share(household, other) - int(paid[other]))
		city.remove_resource(other, int(paid[other]), "to the quarters")
	take_from(city, cohorts, good, float(amount), float(spare[good]), paid)
	spare[good] = float(spare[good]) - float(amount)
	city.add_resource(good, amount, "from the quarters")
	TownLedger.set_share(household, good, TownLedger.get_share(household, good) + amount)

# The common store feeds the hungry of the quarters as it does its own, once the old town's next months are safe. It
# goes by way of the quarters' chest, so a town that holds little in common can give little.
static func feed_from_commons(city: City, cohorts: Array) -> void:
	var lacking: float = -float((city.quarters["chest"] as Dictionary).get("food", 0.0))
	for cohort: Dictionary in cohorts:
		lacking += maxf(0.0, get_use(city, cohort, "food") - TownQuarters.get_goods(cohort, "food"))
	var kept: float = float(city.get_food_consumption_for_population(city.get_total_population()) * Calendar.DAYS_PER_MONTH) * EconomyBalance.QUARTER_COMMONS_KEEPS
	var given: int = int(minf(lacking, float(int(city.resources["food"]) - TownLedger.get_shares_total(city, "food")) - kept))
	if given <= 0:
		return
	city.remove_resource("food", given, "to the hungry of the quarters")
	city.quarters["chest"]["food"] = float((city.quarters["chest"] as Dictionary).get("food", 0.0)) + float(given)

static func take_from(city: City, cohorts: Array, good: String, amount: float, spare: float, paid: Dictionary) -> void:
	for cohort: Dictionary in cohorts:
		var part: float = maxf(0.0, TownQuarters.get_goods(cohort, good) - get_use(city, cohort, good)) / spare
		if part <= 0.0:
			continue
		TownQuarters.add_goods(cohort, good, -amount * part)
		for other: String in paid:
			TownQuarters.add_goods(cohort, other, float(paid[other]) * part)

# --- Living -----------------------------------------------------------------------------------------

static func live(city: City, cohort: Dictionary, tale: Dictionary) -> void:
	var families: int = TownQuarters.count_families(cohort)
	if families == 0:
		return
	var met: Dictionary = {}
	for good: String in BOUGHT:
		var need: float = get_use(city, cohort, good)
		if need <= 0.0:
			met[good] = 1.0
			continue
		var used: float = minf(need, TownQuarters.get_goods(cohort, good))
		TownQuarters.add_goods(cohort, good, -used)
		# The town's chest feeds and warms those who can't.
		if used < need and good in ["food", "wood"]:
			var given: float = minf(need - used, float((city.quarters["chest"] as Dictionary).get(good, 0.0)))
			city.quarters["chest"][good] = float((city.quarters["chest"] as Dictionary).get(good, 0.0)) - given
			used += given
		note(tale, "used", good, used)
		met[good] = used / need
	# What came with a family from the core and has no market here is worn out in the home.
	for good: String in cohort["goods"].keys():
		if not BOUGHT.has(good):
			var worn: float = TownQuarters.get_goods(cohort, good) * 0.1
			TownQuarters.add_goods(cohort, good, -worn)
			note(tale, "used", good, worn)
	var spoiled: float = TownQuarters.get_goods(cohort, "food") * EconomyBalance.QUARTER_SPOILS * GreatWorks.get_factor(city, "spoils")
	TownQuarters.add_goods(cohort, "food", -spoiled)
	tale["spoiled"] = float(tale["spoiled"]) + spoiled
	cohort["hungry"] = int(cohort["hungry"]) + 1 if float(met["food"]) < FED else 0
	cohort["cold"] = int(cohort["cold"]) + 1 if float(met["wood"]) < FED else 0
	var hardship: float = float(HouseholdMigration.HARDSHIP_SHORTAGE_POINTS) * clampf((1.0 - float(met["food"])) * 3.0, 0.0, 1.0) + float(EconomyBalance.COLD_HARDSHIP_POINTS) * clampf((1.0 - float(met["wood"])) * 3.0, 0.0, 1.0)
	if hardship <= 0.0:
		hardship = -float(HouseholdMigration.HARDSHIP_RECOVERY_POINTS) * TownLaws.get_factor(city, "ease") * GreatWorks.get_factor(city, "ease") * CityBread.get_factor(city, "ease") * TownStalls.get_factor(city, "ease")
	cohort["hardship"] = maxf(0.0, float(cohort["hardship"]) + hardship * float(families))
	var reached: float = 0.0
	if float(met["food"]) >= FED and float(met["wood"]) >= FED:
		reached = 1.0 if float(met["tools"]) >= FED and float(met["clothing"]) >= FED else 0.5
		reached += 1.0 if reached == 1.0 and float(met["wares"]) >= FED else 0.0
	cohort["rung"] = lerpf(float(cohort["rung"]), reached * float(families), 0.06)

# Families without a home in a full quarter look for one where there is room.
static func move_out(city: City, rng: RandomNumberGenerator) -> void:
	var room: int = TownQuarters.get_room(city)
	var to: Dictionary = TownQuarters.get_roomiest(city)
	var free: int = room - int(TownQuarters.count_quarter(to)["families"])
	for quarter: Dictionary in TownQuarters.get_list(city):
		var families: int = int(TownQuarters.count_quarter(quarter)["families"])
		var going: int = mini(families - room, free)
		if going <= 0 or quarter == to:
			continue
		free -= going
		for livelihood: String in quarter["cohorts"]:
			var cohort: Dictionary = quarter["cohorts"][livelihood]
			var here: int = TownQuarters.count_families(cohort)
			var some: int = mini(going, TownQuarters.draw(rng, here, float(going) / float(maxi(1, families))))
			if some <= 0:
				continue
			families -= here
			going -= some
			TownQuarters.merge(TownQuarters.get_cohort(to, livelihood), TownQuarters.split(cohort, some, rng))

static func raise_homes(city: City, quarter: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var room: int = TownQuarters.get_room(city)
	# Where thatch is forbidden a roof takes stone as well.
	var stone_each: float = EconomyBalance.LAW_ROOF_STONE if TownLaws.has_law(city, "no_thatch") else 0.0
	var families: int = int(TownQuarters.count_quarter(quarter)["families"])
	var homeless: int = mini(families, room) - int(quarter["homes"])
	if homeless <= 0:
		return
	var building: int = TownQuarters.draw(rng, homeless, EconomyBalance.QUARTER_HOMES_A_MONTH * TownLaws.get_factor(city, "homes"))
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var raised: int = mini(mini(building, TownQuarters.count_families(cohort)), int(TownQuarters.get_goods(cohort, "wood") / EconomyBalance.QUARTER_HOME_WOOD))
		if stone_each > 0.0:
			raised = mini(raised, int(TownQuarters.get_goods(cohort, "stone_blocks") / stone_each))
		if raised <= 0:
			continue
		if stone_each > 0.0:
			TownQuarters.add_goods(cohort, "stone_blocks", -float(raised) * stone_each)
			note(tale, "used", "stone_blocks", float(raised) * stone_each)
		building -= raised
		quarter["homes"] = int(quarter["homes"]) + raised
		tale["homes"] = int(tale["homes"]) + raised
		TownQuarters.add_goods(cohort, "wood", -float(raised) * EconomyBalance.QUARTER_HOME_WOOD)
		note(tale, "used", "wood", float(raised) * EconomyBalance.QUARTER_HOME_WOOD)

# --- Growing ----------------------------------------------------------------------------------------

static func grow(quarter: Dictionary, cohort: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	if TownQuarters.count_families(cohort) == 0:
		return
	bear(quarter, cohort, rng, tale)
	wed(cohort, rng, tale)
	age(cohort, rng)

static func bear(quarter: Dictionary, cohort: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	if int(cohort["hungry"]) > 0:
		return
	var families: int = int(TownQuarters.count_quarter(quarter)["families"])
	var housed: float = clampf(float(quarter["homes"]) / float(maxi(1, families)), 0.0, 1.0)
	# The housed have room to spare, as nearly all homes in the core do; the homeless are left out below.
	var bonus: int = City.BIRTH_FOOD_SURPLUS_BONUS + City.BIRTH_HOUSING_HEADROOM_BONUS
	for index: int in BIRTHS.size():
		var stage: Array = cohort["stages"][index]
		var here: int = int(stage[TownQuarters.FAMILIES])
		if here == 0:
			continue
		# No family bears while two are small or four are at home.
		var free: float = have_fewer(float(stage[TownQuarters.YOUNG]) / here, 2) * have_fewer(float(int(stage[TownQuarters.YOUNG]) + int(stage[TownQuarters.OLDER]) + int(stage[TownQuarters.GROWN])) / here, 4)
		var born: int = TownQuarters.draw(rng, here, float(BIRTHS[index] + bonus) / 300.0 * free * housed * EconomyBalance.QUARTER_BIRTHS)
		stage[TownQuarters.YOUNG] = int(stage[TownQuarters.YOUNG]) + born
		tale["born"] = int(tale["born"]) + born

# The part of families that haven't yet as many children as a home bears, when they have this many on average.
static func have_fewer(mean: float, limit: int) -> float:
	return 1.0 - pow(clampf(mean / float(limit), 0.0, 1.0), limit)

# Grown children pair off; one left over may bring a partner home from outside. The new family takes up its parents' work.
static func wed(cohort: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var grown: int = 0
	for stage: Array in cohort["stages"]:
		grown += int(stage[TownQuarters.GROWN])
	if grown == 0:
		return
	var ready: int = TownQuarters.draw(rng, grown, EconomyBalance.QUARTER_WEDS)
	var couples: int = ready / 2
	var outsiders: int = TownQuarters.draw(rng, grown - couples * 2, EconomyBalance.QUARTER_WEDS_OUTSIDER)
	if couples + outsiders == 0:
		return
	var before: int = TownQuarters.count_families(cohort)
	var going: int = couples * 2 + outsiders
	var pool: int = grown
	for stage: Array in cohort["stages"]:
		var here: int = int(stage[TownQuarters.GROWN])
		var taken: int = going if pool == here else clampi(TownQuarters.draw(rng, going, float(here) / float(maxi(1, pool))), maxi(0, going - (pool - here)), mini(here, going))
		stage[TownQuarters.GROWN] = here - taken
		pool -= here
		going -= taken
	var fresh: int = couples + outsiders
	cohort["stages"][0][TownQuarters.FAMILIES] = int(cohort["stages"][0][TownQuarters.FAMILIES]) + fresh
	tale["wed"] = int(tale["wed"]) + fresh
	tale["came"] = int(tale["came"]) + outsiders
	take_after(cohort, before, fresh, rng)

# New families hold what the families there hold, in the same measure, and learn their work.
static func take_after(cohort: Dictionary, before: int, fresh: int, rng: RandomNumberGenerator) -> void:
	if before <= 0:
		return
	var origins: Dictionary = TownOrigins.own(cohort, before)
	origins[TownOrigins.HERE] = int(origins.get(TownOrigins.HERE, 0)) + fresh
	for sum: String in ["trust", "rung"]:
		cohort[sum] = float(cohort[sum]) * float(before + fresh) / float(before)
	cohort["skill"] = float(cohort["skill"]) * (1.0 + 0.5 * float(fresh) / float(before))
	for value: String in cohort["values"].keys():
		cohort["values"][value] = int(cohort["values"][value]) + TownQuarters.draw(rng, fresh, float(cohort["values"][value]) / float(before))
	var left: int = fresh
	var pool: int = before
	for calling: String in cohort["callings"].keys():
		var here: int = int(cohort["callings"][calling])
		var taken: int = left if pool <= here else TownQuarters.draw(rng, left, float(here) / float(pool))
		pool -= here
		left -= taken
		cohort["callings"][calling] = here + taken

# Each month some at every stage of life pass to the next, and their children are a step older for it.
static func age(cohort: Dictionary, rng: RandomNumberGenerator) -> void:
	var old: Array = cohort["stages"][OLD]
	var last: int = TownQuarters.draw(rng, int(old[TownQuarters.OLDER]), 1.0 / float(Household.CHILD_COHORT_AGING_MONTHS))
	old[TownQuarters.OLDER] = int(old[TownQuarters.OLDER]) - last
	old[TownQuarters.GROWN] = int(old[TownQuarters.GROWN]) + last
	for index: int in range(DURATIONS.size() - 1, -1, -1):
		var from: Array = cohort["stages"][index]
		var to: Array = cohort["stages"][index + 1]
		var here: int = int(from[TownQuarters.FAMILIES])
		var passing: int = TownQuarters.draw(rng, here, 1.0 / float(DURATIONS[index]))
		if passing == 0:
			continue
		var children: Array[int] = [0, 0, 0, 0]
		for column: int in [TownQuarters.YOUNG, TownQuarters.OLDER, TownQuarters.GROWN]:
			children[column] = int(from[column]) if passing == here else TownQuarters.draw(rng, int(from[column]), float(passing) / float(here))
			from[column] = int(from[column]) - children[column]
		from[TownQuarters.FAMILIES] = here - passing
		to[TownQuarters.FAMILIES] = int(to[TownQuarters.FAMILIES]) + passing
		if index == 0:
			for column: int in [TownQuarters.YOUNG, TownQuarters.OLDER, TownQuarters.GROWN]:
				to[column] = int(to[column]) + children[column]
			continue
		to[TownQuarters.OLDER] = int(to[TownQuarters.OLDER]) + children[TownQuarters.YOUNG]
		to[TownQuarters.GROWN] = int(to[TownQuarters.GROWN]) + children[TownQuarters.OLDER] + children[TownQuarters.GROWN]

# --- Dying, leaving, coming -------------------------------------------------------------------------

static func bury(cohort: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var families: int = TownQuarters.count_families(cohort)
	if families == 0:
		return
	# Long hunger or cold kills, the smallest first, as in the core (HouseholdMortality).
	var bad: int = maxi(int(cohort["hungry"]), int(cohort["cold"]))
	if bad > EconomyBalance.HARDSHIP_SUSTAINED_MONTHS:
		var risk: float = minf(EconomyBalance.HARDSHIP_DEATH_CHANCE_MAX, EconomyBalance.HARDSHIP_DEATH_CHANCE_PER_MONTH * float(bad - EconomyBalance.HARDSHIP_SUSTAINED_MONTHS))
		var deaths: int = TownQuarters.draw(rng, families, risk)
		tale["died"] = int(tale["died"]) + deaths
		for column: int in [TownQuarters.YOUNG, TownQuarters.OLDER, TownQuarters.GROWN]:
			for stage: Array in cohort["stages"]:
				var taken: int = mini(deaths, int(stage[column]))
				stage[column] = int(stage[column]) - taken
				deaths -= taken
		lose_adults(cohort, deaths, rng, tale)
	var old: Array = cohort["stages"][OLD]
	if int(old[TownQuarters.FAMILIES]) > 0:
		var alone: float = exp(-float(old[TownQuarters.GROWN]) / float(old[TownQuarters.FAMILIES]))
		var passing: int = TownQuarters.draw(rng, int(old[TownQuarters.FAMILIES]), EconomyBalance.QUARTER_OLD_END * alone)
		if passing > 0:
			end_families(cohort, TownQuarters.split(cohort, passing, rng, OLD), -1, tale)

# Husbands and wives already counted dead. A couple's worth of the lost is a family ended.
static func lose_adults(cohort: Dictionary, deaths: int, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var families: int = TownQuarters.count_families(cohort)
	cohort["lost"] = int(cohort["lost"]) + deaths
	var ended: int = maxi(0, int(cohort["lost"]) - families)
	if ended > 0:
		end_families(cohort, TownQuarters.split(cohort, mini(ended, families), rng), 2 * mini(ended, families), tale)

# Families that have come to an end: what they had and any child left go to the neighbours they lived among. `lost` is
# how many of their adults were already counted dead, or -1 to bury them now.
static func end_families(cohort: Dictionary, part: Dictionary, lost: int, tale: Dictionary) -> void:
	var adults: int = TownQuarters.count_families(part) * 2 - int(part["lost"])
	if lost >= 0:
		# The dead are already in the tale; their places in the count go with the couples.
		cohort["lost"] = maxi(0, int(cohort["lost"]) - adults)
	else:
		tale["died"] = int(tale["died"]) + adults
	var left: Dictionary = TownQuarters.make_cohort()
	left["goods"] = part["goods"]
	left["purse"] = part["purse"]
	var home: int = 3
	if TownQuarters.count_families(cohort) == 0:
		tale["left"] = int(tale["left"]) + TownQuarters.count_children(part)
	else:
		for stage: Array in part["stages"]:
			for column: int in [TownQuarters.YOUNG, TownQuarters.OLDER, TownQuarters.GROWN]:
				left["stages"][home][column] = int(left["stages"][home][column]) + int(stage[column])
	TownQuarters.merge(cohort, left)

static func leave(cohort: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var families: int = TownQuarters.count_families(cohort)
	if families == 0 or int(cohort["hungry"]) + int(cohort["cold"]) == 0:
		return
	var over: float = float(cohort["hardship"]) / float(families) - EconomyBalance.QUARTER_BEARS
	var going: int = TownQuarters.draw(rng, families, over * EconomyBalance.QUARTER_LEAVES)
	if going <= 0:
		return
	var part: Dictionary = TownQuarters.split(cohort, going, rng)
	tale["families_left"] = int(tale["families_left"]) + going
	tale["left"] = int(tale["left"]) + TownQuarters.count_people(part)
	# Debts and money owed stay behind with those who dealt with them, so the town's purses still balance.
	cohort["purse"] = float(cohort["purse"]) + float(part["purse"])

static func change_work(quarter: Dictionary, hauls: Dictionary, outlook: Dictionary, rng: RandomNumberGenerator, tale: Dictionary, into_crafts: float = 1.0) -> void:
	var prospects: Dictionary = {}
	var best: float = 0.0
	for livelihood: String in TownQuarters.LIVELIHOODS:
		prospects[livelihood] = get_prospect(outlook, quarter, livelihood, hauls)
		best = maxf(best, float(prospects[livelihood]))
	if best <= 0.0:
		return
	var moves: Array = []
	for livelihood: String in quarter["cohorts"]:
		var cohort: Dictionary = quarter["cohorts"][livelihood]
		var families: int = TownQuarters.count_families(cohort)
		if families == 0:
			continue
		var gap: float = 1.0 - float(prospects[livelihood]) / best
		var movers: int = TownQuarters.draw(rng, families, EconomyBalance.QUARTER_MOVES * gap * gap)
		if movers > 0:
			var leanings: Dictionary = get_leanings(prospects, float(prospects[livelihood]), cohort)
			var all: float = 0.0
			var open: float = 0.0
			for to: String in leanings:
				all += float(leanings[to])
				# A law may keep new hands out of the crafts, and those turned away stay where they are.
				leanings[to] = float(leanings[to]) * (into_crafts if TownLaws.CRAFTS.has(to) else 1.0)
				open += float(leanings[to])
			if into_crafts < 1.0 and all > 0.0:
				movers = roundi(movers * open / all)
			var bound: Dictionary = deal_out(rng, movers, leanings)
			for to: String in bound:
				moves.append([livelihood, to, bound[to]])
	for move: Array in moves:
		var part: Dictionary = TownQuarters.split(quarter["cohorts"][move[0]], int(move[2]), rng)
		var count: int = TownQuarters.count_families(part)
		if count == 0:
			continue
		part["skill"] = float(part["skill"]) * 0.3
		part["callings"] = {"": count}
		tale["moved"] = int(tale["moved"]) + count
		TownQuarters.merge(TownQuarters.get_cohort(quarter, move[1]), part)

# How strongly each livelihood that pays better than `floor_pay` draws: the better it pays, and the more it calls to them.
static func get_leanings(prospects: Dictionary, floor_pay: float, cohort: Dictionary = {}) -> Dictionary:
	var weights: Dictionary = {}
	for livelihood: String in prospects:
		var over: float = float(prospects[livelihood]) - floor_pay
		if over > 0.0:
			weights[livelihood] = over * over
	if not cohort.is_empty():
		var families: float = maxf(1.0, float(TownQuarters.count_families(cohort)))
		for calling: String in TownQuarters.CALLINGS:
			var livelihood: String = TownQuarters.CALLINGS[calling]
			if weights.has(livelihood):
				weights[livelihood] = float(weights[livelihood]) * (1.0 + float(cohort["values"].get(calling, 0)) / families)
	return weights

# So many dealt out by lot among weighted places.
static func deal_out(rng: RandomNumberGenerator, count: int, weights: Dictionary) -> Dictionary:
	var dealt: Dictionary = {}
	var total: float = weights.values().reduce(func(sum: float, each: float) -> float: return sum + each, 0.0)
	for place: String in weights:
		if count <= 0 or total <= 0.0:
			break
		var taken: int = TownQuarters.draw(rng, count, float(weights[place]) / total)
		total -= float(weights[place])
		count -= taken
		if taken > 0:
			dealt[place] = taken
	return dealt

# Word gets about of a town where people eat, find ground and live well: the whole town, old and new. Counted by the
# quarters alone, a first quarter of two families drew almost nobody, and no town in a real game ever passed 200 people.
static func arrive(city: City, hauls: Dictionary, outlook: Dictionary, rng: RandomNumberGenerator, tale: Dictionary) -> void:
	var cohorts: Array = get_cohorts(city)
	var families: int = 0
	var food: float = 0.0
	var need: float = 0.0
	var rung: float = 0.0
	for cohort: Dictionary in cohorts:
		families += TownQuarters.count_families(cohort)
		food += TownQuarters.get_goods(cohort, "food")
		need += get_use(city, cohort, "food")
		rung += float(cohort["rung"])
	for household: Household in city.households:
		families += 1
		rung += float(household.ladder_rung)
		food += household.larder
	food += float(int(city.resources["food"]))
	need += float(city.get_food_consumption_for_population(city.get_total_population()) * Calendar.DAYS_PER_MONTH)
	if families == 0:
		return
	var plenty: float = clampf(food / maxf(1.0, need) - 1.0, 0.0, 1.0)
	var homeless: float = 0.0
	for quarter: Dictionary in TownQuarters.get_list(city):
		homeless += maxf(0.0, float(int(TownQuarters.count_quarter(quarter)["families"]) - int(quarter["homes"])))
	var appeal: float = plenty * clampf(1.0 - 4.0 * homeless / float(families), 0.0, 1.0) * (0.4 + 0.3 * rung / float(families))
	var chance: float = EconomyBalance.QUARTER_DRAW * appeal * TownLaws.get_factor(city, "arrivals") * GreatWorks.get_factor(city, "arrivals") * CityBread.get_factor(city, "arrivals") * TownStalls.get_factor(city, "arrivals") * GoodName.get_factor(city)
	var coming: int = TownQuarters.draw(rng, families, chance * WorldTowns.get_answered(city, families * chance))
	var quarter: Dictionary = TownQuarters.get_roomiest(city)
	if coming == 0 or QuarterTroubles.is_shut(city, quarter):
		return
	var prospects: Dictionary = {}
	for livelihood: String in TownQuarters.LIVELIHOODS:
		prospects[livelihood] = get_prospect(outlook, quarter, livelihood, hauls)
	var by_work: Dictionary = deal_out(rng, coming, get_leanings(prospects, 0.0))
	var held: Dictionary = WordHome.get_chances(city, quarter, HouseholdMigration.get_regional_value_counts(city))
	for livelihood: String in by_work:
		var count: int = by_work[livelihood]
		var part: Dictionary = TownQuarters.make_cohort()
		var newlywed: int = TownQuarters.draw(rng, count, float(HouseholdMigration.NEWLYWED_ARRIVAL_CHANCE) / 100.0)
		part["stages"][0][TownQuarters.FAMILIES] = newlywed
		part["stages"][1][TownQuarters.FAMILIES] = count - newlywed
		part["stages"][1][TownQuarters.YOUNG] = count - newlywed + TownQuarters.draw(rng, count - newlywed, 0.5)
		part["callings"][""] = count
		part["origins"] = TownOrigins.deal_arrivals(city, count, rng)
		for value: String in held:
			var holders: int = TownQuarters.draw(rng, count, float(held[value]))
			if holders > 0:
				part["values"][value] = holders
		tale["came"] = int(tale["came"]) + TownQuarters.count_people(part)
		tale["families_came"] = int(tale["families_came"]) + count
		TownQuarters.merge(TownQuarters.get_cohort(quarter, livelihood), part)
