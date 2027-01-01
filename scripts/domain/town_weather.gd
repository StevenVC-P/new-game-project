class_name TownWeather
extends RefCounted

# What the weather does (docs/DEFINITION_OF_DONE.md, "No two games alike"; numbers in EconomyBalance, Weather).
# Before this every year was like the last. Each season is now fair, good or bad over a whole stretch of country:
# towns near each other share it, and a nation whose harvests failed (NationPolicy) is a nation where the summer did.
#
# - It works through what is already there: what fields and gardens bring in, and how much wood a winter burns. A
#   store, a neighbour or a second trade is what carries a town through, so prosperity isn't resilience.
# - The land matters. A field by running water stands a drought and suffers a wet summer; on dry land a wet summer
#   is a blessing.
# - A season is settled when the one before it begins, and its signs show a month ahead. Signs can be wrong or
#   missed; families who watch omens see more of them, and more that aren't there.
# - When the crops are failing the town may answer once: everyone out to save them (other work suffers), the rites
#   (costs food; the devout take heart, the worldly don't), or nothing.
# - The first calendar year is fair until its winter: a new town has no store to meet a bad season with.
#
# On City.weather, {} when off: {"seed", "season" (count since the start), "now", "next", "sign": {"kind", "by"},
# "answer", "bad": [{"day", "kind"}]}. A bare City has none.

const FAIR: String = "fair"
# Only where the town lives under the world's own weather (Perils).
const FLOOD: String = TroubledCountry.FLOOD
const NOT_BEGUN: int = -1
const SPRING: int = 0
const SUMMER: int = 1
const AUTUMN: int = 2
const WINTER: int = 3

const LATE_FROST: String = "late_frost"
const EARLY_SPRING: String = "early_spring"
const DROUGHT: String = "drought"
const WET_SUMMER: String = "wet_summer"
const KIND_SUMMER: String = "kind_summer"
const STORMS: String = "storms"
const GOLDEN_AUTUMN: String = "golden_autumn"
const HARD_WINTER: String = "hard_winter"
const MILD_WINTER: String = "mild_winter"

const NAMES: Dictionary = {
	LATE_FROST: "A late frost", EARLY_SPRING: "An early spring", DROUGHT: "Drought", WET_SUMMER: "A drowned summer",
	KIND_SUMMER: "A kind summer", STORMS: "Storms at harvest", GOLDEN_AUTUMN: "A golden autumn",
	HARD_WINTER: "A hard winter", MILD_WINTER: "A mild winter", FLOOD: "The river is over its banks",
}
const TOLD: Dictionary = {
	LATE_FROST: "Frost came back after the sowing and took much of what had sprouted.",
	EARLY_SPRING: "The ground warmed early, and everything is ahead of itself.",
	DROUGHT: "No rain to speak of. The upper fields are cracking; those by the water still stand.",
	WET_SUMMER: "It has rained for weeks. The low fields are under water and the grain is rotting where it stands.",
	KIND_SUMMER: "Sun and rain in their right turn. The fields have seldom looked better.",
	STORMS: "Storms have flattened the grain just as it was ready to cut.",
	GOLDEN_AUTUMN: "Dry, bright days: nothing is being lost to the weather.",
	HARD_WINTER: "The cold is worse than anyone here remembers. Hearths burn more to do less.",
	MILD_WINTER: "It has hardly frozen. The woodpiles are lasting.",
	FLOOD: "The river has come up over the low ground, and what was sown there is under it.",
}
# What shows a month before, said of the season to come.
const SIGNS: Dictionary = {
	LATE_FROST: "the buds are holding back, and there may be frost after the sowing",
	EARLY_SPRING: "the birds are back early, and spring may be too",
	DROUGHT: "the streams are low for the time of year, and the summer may be dry",
	WET_SUMMER: "the frogs have climbed out of the ditches, and the summer may be a wet one",
	KIND_SUMMER: "the hay smells right, and the summer should be a good one",
	STORMS: "the swallows are flying low, and there may be storms at harvest",
	GOLDEN_AUTUMN: "the evenings are clear, and the harvest should come in dry",
	HARD_WINTER: "the onions have thick skins, and the winter may be a hard one",
	MILD_WINTER: "the squirrels are in no hurry, and the winter may be mild",
	FLOOD: "the river is high for the time of year, and may come over its banks",
}
const PREPARE: Dictionary = {
	LATE_FROST: "Food in store is what a poor spring takes.",
	DROUGHT: "Fields by the water would stand it best; food in store covers the rest.",
	WET_SUMMER: "Fields away from the river would stand it best; food in store covers the rest.",
	STORMS: "Food in store is what a poor harvest takes.",
	FLOOD: "Fields away from the river would stand it best; food in store covers the rest.",
	HARD_WINTER: "Every hearth will want more wood than last year.",
}
const FAILS_CROPS: Array[String] = [LATE_FROST, DROUGHT, WET_SUMMER, STORMS, FLOOD]

const SAVE_CROPS: String = "save"
const RITES: String = "rites"
const LEAVE: String = "leave"

# --- On and off --------------------------------------------------------------------------------------------

static func is_on(city: City) -> bool:
	return not city.weather.is_empty()

# `world_seed` is shared by every town of a world, so neighbours have the same weather.
static func turn_on(city: City, world_seed: int) -> void:
	if is_on(city):
		return
	# Its season is read on its first day: before that a town has no date.
	city.weather = {"seed": world_seed, "season": NOT_BEGUN, "now": FAIR, "next": FAIR, "sign": {}, "answer": "", "bad": []}

# A town founded from another goes on with the same years; its own country decides from the next season on.
static func carry_on(parent: City, town: City) -> void:
	if is_on(parent):
		town.weather = {"seed": parent.weather["seed"], "season": parent.weather["season"], "now": parent.weather["now"], "next": parent.weather["next"], "sign": {}, "answer": "", "bad": []}

static func get_now(city: City) -> String:
	return str(city.weather.get("now", FAIR))

# --- The seasons ---------------------------------------------------------------------------------------------

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var season: int = city.get_season_index()
	if int(city.weather["season"]) == NOT_BEGUN:
		city.weather["season"] = season
		city.weather["next"] = roll_season(city, season + 1)
	elif season != int(city.weather["season"]) % 4:
		begin_season(city)
	elif (city.get_day_of_year() - 1) % (Calendar.DAYS_PER_YEAR / 4) == Calendar.DAYS_PER_YEAR / 4 - EconomyBalance.WEATHER_SIGN_DAYS:
		city.weather["sign"] = read_signs(city)

static func begin_season(city: City) -> void:
	var count: int = int(city.weather["season"]) + 1
	city.weather["season"] = count
	city.weather["now"] = city.weather["next"]
	city.weather["next"] = roll_season(city, count + 1)
	city.weather["sign"] = {}
	city.weather["answer"] = ""
	var now: String = get_now(city)
	if FAILS_CROPS.has(now) or now == HARD_WINTER:
		(city.weather["bad"] as Array).append({"day": city.construction.day, "kind": now})
		city.settlement.record("weather_%d" % count, NAMES[now])

# The weather of the season numbered `count` (0 the first spring), the same for every town in its country.
static func roll_season(city: City, count: int) -> String:
	if Perils.is_felt(city):
		return Perils.get_kind(city, count)
	var season: int = count % 4
	# The first year's spring, summer and autumn.
	if count < WINTER:
		return FAIR
	var site: Vector2i = city.global_site if city.global_site.x >= 0 else Vector2i(city.tile)
	var country: Vector2i = site / EconomyBalance.WEATHER_COUNTRY_TILES
	var place: Variant = [country.x, country.y]
	var odds: Dictionary = EconomyBalance.WEATHER_ODDS[season]
	if season == SUMMER and NationCoin.has_crown(city):
		match get_nation_harvest(city):
			NationPolicy.POOR_HARVEST:
				place = str(city.nation["name"])
				odds = EconomyBalance.WEATHER_FAILED_SUMMER
			NationPolicy.GOOD_YEARS:
				return KIND_SUMMER
			_:
				odds = EconomyBalance.WEATHER_ORDINARY_SUMMER
	var die: int = posmod(hash([int(city.weather["seed"]), place, count, "weather"]), 100)
	for kind: String in odds:
		die -= int(odds[kind])
		if die < 0:
			return kind
	return FAIR

# What the nation will say of the summer now being settled, when it next takes stock after the harvest. Asked as
# spring begins; a town that rules itself has no nation's harvest to share.
static func get_nation_harvest(city: City) -> String:
	if OwnNation.is_ruled(city):
		return NationPolicy.PEACE
	var month: int = int(city.resources.get("migration_month_index", 0)) + EconomyBalance.WEATHER_MONTHS_TO_HARVEST
	while month % 12 != NationPolicy.roll(city.nation, "month", 12):
		month += 1
	return NationPolicy.get_event(city.nation, month / 12)

# --- What it does ------------------------------------------------------------------------------------------

# What a field or garden brings in against a fair season, by the ground it stands on.
static func get_crop_factor(city: City, by_water: bool) -> float:
	return get_season_factor(city, by_water) * TownShocks.get_crop(city)

static func get_season_factor(city: City, by_water: bool) -> float:
	var now: String = get_now(city)
	if not EconomyBalance.WEATHER_CROPS.has(now):
		return 1.0
	var factor: float = float(EconomyBalance.WEATHER_CROPS[now])
	var moisture: float = float((city.site_profile.climate if city.site_profile != null else {}).get("moisture", 0.5))
	if now == WET_SUMMER and moisture < EconomyBalance.WEATHER_DRY_LAND:
		factor = float(EconomyBalance.WEATHER_CROPS[KIND_SUMMER])
	elif now == DROUGHT and moisture > EconomyBalance.WEATHER_WET_LAND:
		factor = 1.0 - (1.0 - factor) * EconomyBalance.WEATHER_WATER_SPARES
	elif by_water and now == DROUGHT:
		factor = 1.0 - (1.0 - factor) * EconomyBalance.WEATHER_WATER_SPARES
	elif by_water and now == WET_SUMMER:
		factor *= EconomyBalance.WEATHER_WATER_DROWNS
	elif by_water and now == FLOOD:
		factor *= EconomyBalance.WEATHER_FLOOD_DROWNS
	if factor < 1.0 and str(city.weather["answer"]) == SAVE_CROPS:
		factor += (1.0 - factor) * EconomyBalance.WEATHER_SAVED
	return factor

# What the weather leaves of a workplace's output today (TownLand.get_output_factor).
static func get_output_factor(city: City, building: Building) -> float:
	if not is_on(city):
		return 1.0
	var now: String = get_now(city)
	if TownLogistics.is_field(building):
		var by_water: bool = now in [DROUGHT, WET_SUMMER, FLOOD] and city.land.has_map() and city.land.count_near(building.tile, building.size, EconomyBalance.WEATHER_WATER_REACH, "flowing_water") > 0
		return get_crop_factor(city, by_water)
	return EconomyBalance.WEATHER_HANDS_LEFT if str(city.weather["answer"]) == SAVE_CROPS else 1.0

# How much warmer or colder than usual, in the climate's own measure (TownFuel.get_warmth). Only the winter being
# lived is known: what a town lays by, it lays by for an ordinary one.
static func get_warmth_change(city: City, season: int) -> float:
	if not is_on(city) or season != WINTER or city.get_season_index() != WINTER:
		return 0.0
	return float(EconomyBalance.WEATHER_WARMTH.get(get_now(city), 0.0))

# --- Signs --------------------------------------------------------------------------------------------------

# Who reads the signs, and what they make of them: {} when nobody sees any. A watcher of omens sees nearly every
# true sign and some false ones; a family of the soil sees most; a town with neither sees half.
static func read_signs(city: City) -> Dictionary:
	var reader: Household = null
	var skill: String = "others"
	for wanted: String in ["omen_watchers", "soil"]:
		for household: Household in city.households:
			if CultureValues.has_value(household.values, wanted):
				reader = household
				skill = wanted
				break
		if reader != null:
			break
	if reader == null and not city.households.is_empty():
		reader = city.households[0]
	if reader == null:
		return {}
	var chances: Dictionary = EconomyBalance.WEATHER_SIGNS[skill]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.weather["season"]), "signs"])
	var next: String = city.weather["next"]
	var seen: String = ""
	if next != FAIR:
		seen = next if rng.randi_range(0, 99) < int(chances["true"]) else ""
	elif rng.randi_range(0, 99) < int(chances["false"]):
		var kinds: Array = (EconomyBalance.WEATHER_ODDS[(int(city.weather["season"]) + 1) % 4] as Dictionary).keys()
		seen = kinds[rng.randi_range(0, kinds.size() - 1)]
	return {"kind": seen, "by": reader.id} if seen != "" else {}

# --- The town's answer --------------------------------------------------------------------------------------

static func can_answer(city: City) -> bool:
	return is_on(city) and FAILS_CROPS.has(get_now(city)) and str(city.weather["answer"]) == ""

static func get_rites_cost(city: City) -> int:
	return maxi(1, roundi(city.get_total_population() * EconomyBalance.WEATHER_RITES_FOOD))

static func act(city: City, option: Dictionary) -> void:
	if not can_answer(city):
		return
	var answer: String = str(option.get("do", ""))
	if not [SAVE_CROPS, RITES, LEAVE].has(answer) or (answer == RITES and TownLedger.get_community(city, "food") < get_rites_cost(city)):
		return
	city.weather["answer"] = answer
	if answer == RITES:
		city.remove_resource("food", get_rites_cost(city), "rites")
	var felt: Dictionary = EconomyBalance.WEATHER_FELT[answer]
	var words: Dictionary = {SAVE_CROPS: "everyone was called out to save the crops", RITES: "the town held the rites when the crops failed", LEAVE: "the leaders let the crops fail"}
	for household: Household in city.households:
		var by: float = get_feeling(household, felt)
		if by != 0.0:
			city.social.adjust_trust(household, by, words[answer])
	if answer != LEAVE:
		city.settlement.record("weather_answer_%d" % int(city.weather["season"]), "The town turned out to save the crops" if answer == SAVE_CROPS else "The town held the rites over its failing fields")

# How a family takes an answer, by what it holds.
static func get_feeling(household: Household, felt: Dictionary) -> float:
	var by: float = 0.0
	for value: String in felt:
		if CultureValues.has_value(household.values, value):
			by += float(felt[value])
	return clampf(by, -EconomyBalance.WEATHER_FELT_MOST, EconomyBalance.WEATHER_FELT_MOST)

# "4 families would take heart, 2 would think less of it."
static func describe_feeling(city: City, answer: String) -> String:
	var pleased: int = 0
	var displeased: int = 0
	for household: Household in city.households:
		var by: float = get_feeling(household, EconomyBalance.WEATHER_FELT[answer])
		pleased += 1 if by > 0.0 else 0
		displeased += 1 if by < 0.0 else 0
	if pleased == 0 and displeased == 0:
		return "no one minds much"
	return "%d %s of it, %d less" % [pleased, "thinks better" if pleased == 1 else "think better", displeased]

# --- What the player reads ----------------------------------------------------------------------------------

# "Drought: No rain to speak of. ..." for a season out of the ordinary, "" for a fair one.
static func describe_now(city: City) -> String:
	var now: String = get_now(city)
	return "" if now == FAIR else str(TOLD[now])

static func describe_loss(city: City) -> String:
	var away: int = roundi((1.0 - get_crop_factor(city, false)) * 100.0)
	var near: int = roundi((1.0 - get_crop_factor(city, true)) * 100.0)
	if away <= 0:
		return "On land as dry as this, the fields are the better for it."
	return "Fields bring in %d%% less this season." % away if away == near else "Fields bring in %d%% less this season, and %d%% less by the water." % [away, near]

# Cards for Needs attention, as CommonWoods.get_cards.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	var now: String = get_now(city)
	if now != FAIR:
		var lines: Array = [describe_now(city)]
		var buttons: Array = []
		if FAILS_CROPS.has(now):
			lines.append(describe_loss(city))
			if can_answer(city) and get_crop_factor(city, false) < 1.0:
				lines.append("Everyone out to the fields: saves %d%% of what would be lost, and all other work brings in %d%% less until the season turns; %s." % [roundi(EconomyBalance.WEATHER_SAVED * 100.0), roundi((1.0 - EconomyBalance.WEATHER_HANDS_LEFT) * 100.0), describe_feeling(city, SAVE_CROPS)])
				buttons.append({"text": "Everyone out to the fields", "action": {"action": "weather", "do": SAVE_CROPS}})
				var cost: int = get_rites_cost(city)
				if TownLedger.get_community(city, "food") >= cost:
					lines.append("Hold the rites: %d food from the common store, and nothing saved but heart; %s." % [cost, describe_feeling(city, RITES)])
					buttons.append({"text": "Hold the rites", "action": {"action": "weather", "do": RITES}})
				lines.append("Leave it to each family: %s." % describe_feeling(city, LEAVE))
				buttons.append({"text": "Leave it to each family", "action": {"action": "weather", "do": LEAVE}})
		elif now == HARD_WINTER:
			lines.append("Each hearth needs more wood than in an ordinary winter.")
		cards.append({"title": NAMES[now], "lines": lines, "buttons": buttons, "alert": not buttons.is_empty()})
	var sign: Dictionary = city.weather["sign"]
	if not sign.is_empty():
		var reader: Household = city.get_household_by_id(int(sign["by"]))
		var said: String = "%s %s." % [city.get_household_label(reader.id) + " says" if reader != null else "The old people say", SIGNS[sign["kind"]]]
		var lines: Array = [said]
		if PREPARE.has(sign["kind"]):
			lines.append(PREPARE[sign["kind"]])
		cards.append({"title": "Signs of the season to come", "lines": lines, "buttons": [], "alert": false})
	return cards
