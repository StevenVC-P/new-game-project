class_name SiteSurvey
extends RefCounted

# Plain-language survey of a founding site, read from the town map the player will actually get
# (the map is generated when the site is picked and reused at founding). Regional measures alone
# misled: most sites read as poor farmland although every town map holds room for many farms.
#
# Thresholds come from the spread of real town maps on the continuous regional map
# (tests/sim/town_map_probe.gd, 80 sites in 20 frontier regions, 2026-10-26): fertile tiles
# 118-1196 (quartiles 182 / 364 / 619), tree tiles 90-2115 (quartiles 191 / 290 / 512). About a
# quarter of sites read as limited and a quarter as rich.

const FARMLAND_RICH_TILES: int = 600
const FARMLAND_FAIR_TILES: int = 200
const FOREST_DENSE_TILES: int = 500
const FOREST_SOME_TILES: int = 200

static func get_lines(local_map: Array, profile: SettlementSiteProfile) -> Array[String]:
	var fertile: int = 0
	var trees: int = 0
	var rough: int = 0
	var water_kinds: Dictionary = {}
	var deposits: Dictionary = {}
	for row in local_map:
		for tile in row:
			if tile["is_fertile"] == true:
				fertile += 1
			if tile["has_trees"] == true:
				trees += 1
			if tile["type"] == "water":
				var kind: String = tile.get("water_kind", "river")
				water_kinds[kind] = int(water_kinds.get(kind, 0)) + 1
			elif tile["type"] == "rough":
				rough += 1
			var resource: String = tile.get("resource", "none")
			if resource != "none":
				deposits[resource] = true
			if str(tile.get("stone_kind", "")) == TownDeposits.LIMESTONE:
				deposits[TownDeposits.LIMESTONE] = true

	var lines: Array[String] = []
	lines.append("Farmland: " + _level(fertile, FARMLAND_RICH_TILES, FARMLAND_FAIR_TILES, "rich", "fair", "limited"))
	lines.append("Forest: " + _level(trees, FOREST_DENSE_TILES, FOREST_SOME_TILES, "dense", "some", "light"))
	# What homes here would be of, so a country can be chosen for it (LocalMaterials).
	if profile != null and profile.climate.has("rock"):
		lines.append(LocalMaterials.describe_land(profile.climate))
	lines.append("Water: " + _water_text(water_kinds))
	lines.append("Rough ground: " + ("some" if rough > 0 else "none"))
	if deposits.has(TownDeposits.STONE) or deposits.has("iron"):
		var text: String = "Stone/ore: " + _deposit_text(deposits) + " on the town map"
		# How much a quarry on its best stone would cut (TownDeposits), and whether lime can be burnt.
		if deposits.has(TownDeposits.STONE):
			text += " (%s quarry stone%s)" % [TownDeposits.describe_quality(TownDeposits.get_best_quarry_factor(local_map)), ", limestone among it" if deposits.has(TownDeposits.LIMESTONE) else ""]
		lines.append(text)
	elif profile != null and profile.nearest_resource_distance >= 0:
		lines.append("Stone/ore: in the region, " + str(profile.nearest_resource_distance) + " tiles away")
	else:
		lines.append("Stone/ore: none nearby")
	# Clay for bricks, by the water (sprint S5).
	lines.append("Clay: " + ("%s by the water" % TownDeposits.describe_quality(TownDeposits.get_best_factor(local_map, TownDeposits.CLAY)) if deposits.has(TownDeposits.CLAY) else "none"))
	lines.append(_iron_text(local_map, deposits.has(TownDeposits.IRON)))
	return lines

# Iron for tools under the iron trial (C3a, IronLine; docs/TOOLS_LINE_BRIEF.md, owner call 1): a
# smelter stands on the ore and burns charcoal from woods within IRON_WOODS_REACH (the placement's woodcutter radius). Without ore the
# town's iron can only be bought.
const IRON_WOODS_REACH: int = 5

static func _iron_text(local_map: Array, has_ore: bool) -> String:
	if not has_ore:
		return "Iron: none in reach"
	for y in range(local_map.size()):
		for x in range((local_map[y] as Array).size()):
			if TownDeposits.is_deposit(local_map[y][x], TownDeposits.IRON) and _has_trees_near(local_map, Vector2i(x, y), IRON_WOODS_REACH):
				return "Iron: ore with woods by it to burn for charcoal"
	return "Iron: ore, but no woods by it to burn for charcoal"

static func _has_trees_near(local_map: Array, at: Vector2i, reach: int) -> bool:
	for y in range(maxi(0, at.y - reach), mini(local_map.size(), at.y + reach + 1)):
		for x in range(maxi(0, at.x - reach), mini((local_map[y] as Array).size(), at.x + reach + 1)):
			if (local_map[y][x] as Dictionary).get("has_trees", false) == true:
				return true
	return false

# The kind of water most of the town's water is.
static func _water_text(water_kinds: Dictionary) -> String:
	var kind: String = ""
	var most: int = 0
	for candidate: String in water_kinds.keys():
		if int(water_kinds[candidate]) > most:
			most = int(water_kinds[candidate])
			kind = candidate
	match kind:
		"":
			return "none"
		"sea":
			return "sea coast"
		"lake":
			return "lakeshore"
	return "river runs through"

static func _deposit_text(deposits: Dictionary) -> String:
	if deposits.has("stone") and deposits.has("iron"):
		return "stone and ore"
	if deposits.has("iron"):
		return "ore"
	return "stone"

static func _level(value: int, high: int, middle: int, high_word: String, middle_word: String, low_word: String) -> String:
	if value >= high:
		return high_word
	if value >= middle:
		return middle_word
	return low_word

# --- What the land means (sprint GEO1b) ----------------------------------------------------------
# The survey above says what the land holds; the assessment says what it will mean for the founders,
# from the same town map and the economy's own numbers (EconomyBalance; nothing here is a rule the
# game plays by). Assessment tools reveal conditions and never change them (roadmap settled
# decision 3): every function below only reads the map.

# "Near the heart": tiles whose middle lies within this many tiles of the town map's middle, where
# founding clears the heart (LocalCityMapGenerator.CENTER_CLEAR_RADIUS). Twice a woodcutter's full
# felling reach (WOODCUTTER_FULL_DISTANCE): a woodcutter standing just beyond the heart's clearing
# fells its full rate out to about here. Woods, farmland, water and pasture are all judged in it.
const NEAR_HEART_TILES: float = 2.0 * EconomyBalance.WOODCUTTER_FULL_DISTANCE
# Whether fetching water costs families time in the game being founded (TownWater), as it does in every game
# founded from the menu. The dry-heart line shows only then; a tool that founds a town without it turns this off.
static var water_time_on: bool = true
# The likely first hardship is the tighter of fuel and food: fuel when the woods near the heart hold
# fewer than FUEL_SHORT_YEARS of the founders' hearth wood, food when the land near the heart feeds
# fewer than FOOD_TIGHT_RATIO times the founders, at a new field's or full catch's yield. Survey
# wording thresholds, judged before any comparison: about a decade of fuel is when a family would
# see the near woods thin, and twice the founders is the room a town needs to grow its first
# generation.
const FUEL_SHORT_YEARS: float = 10.0
const FOOD_TIGHT_RATIO: float = 2.0
# Below this many years of firewood, with food tight as well, no town has lived: 64 played on four such sites, eight
# years each, all died, most in the first (docs/HUNGRY_FAMILIES.md). Either alone was survived.
const FUEL_DEADLY_YEARS: float = 3.0
const SEASON_WORDS: Array[String] = ["spring", "summer", "autumn", "winter"]

# The numbers behind the meaning lines. `climate` empty reads the profile's (or the default);
# `people` the founders' head count, -1 for a founding town's usual (FOUNDING_FAMILIES of
# City.STARTING_HOUSEHOLD_POPULATION).
static func get_assessment(local_map: Array, profile: SettlementSiteProfile, climate: Dictionary = {}, people: int = -1) -> Dictionary:
	if climate.is_empty():
		climate = profile.climate if profile != null else LocalCityMapGenerator.DEFAULT_CLIMATE
	if people < 0:
		people = EconomyBalance.FOUNDING_FAMILIES * City.STARTING_HOUSEHOLD_POPULATION
	var family_size: float = float(people) / float(EconomyBalance.FOUNDING_FAMILIES) if people > 0 else float(City.STARTING_HOUSEHOLD_POPULATION)
	var temperature: float = float(climate.get("temperature", 0.55))

	# Winter fuel, as TownFuel reckons a season's coldness, for every founder in a proper timber home:
	# the years the woods last are judged at homes, not at the first winter's shelters, which burn
	# ROUGH_SHELTER_FUEL_FACTOR as much.
	var cold_seasons: Array[String] = []
	var fuel_per_year: float = 0.0
	for season in range(4):
		var coldness: float = get_coldness(temperature, season)
		if coldness > 0.0:
			cold_seasons.append(SEASON_WORDS[season])
		fuel_per_year += float(people) * EconomyBalance.FUEL_PER_PERSON_DAY * coldness * float(Calendar.DAYS_PER_YEAR) / 4.0

	var timber_near: int = 0
	var woods_near: int = 0
	var farmland_near: int = 0
	var water_near: int = 0
	var pasture_near: int = 0
	# Fresh water (river, lake or stream, not sea) near the heart: drinking water (TownWater, URB1a).
	var drinking_near: int = 0
	var stone_tiles: int = 0
	var limestone_tiles: int = 0
	var clay_tiles: int = 0
	var water_tiles: int = 0
	var woods_tiles: int = 0
	var height: int = local_map.size()
	var width: int = (local_map[0] as Array).size() if height > 0 else 0
	var heart: Vector2 = Vector2(width, height) * 0.5
	for y in range(height):
		var row: Array = local_map[y]
		for x in range(row.size()):
			var tile: Dictionary = row[x]
			if TownDeposits.is_stone(tile):
				stone_tiles += 1
				if str(tile.get("stone_kind", "")) == TownDeposits.LIMESTONE:
					limestone_tiles += 1
			elif TownDeposits.is_deposit(tile, TownDeposits.CLAY):
				clay_tiles += 1
			water_tiles += TownLand.get_tile_worth(tile, "water")
			woods_tiles += TownLand.get_tile_worth(tile, "woods")
			if Vector2(x + 0.5, y + 0.5).distance_to(heart) > NEAR_HEART_TILES:
				continue
			timber_near += TownWoodland.get_timber(tile)
			woods_near += TownLand.get_tile_worth(tile, "woods")
			water_near += TownLand.get_tile_worth(tile, "water")
			pasture_near += TownLand.get_tile_worth(tile, "pasture")
			drinking_near += 1 if TownWater.is_fresh(tile) else 0
			if TownLenses.is_open_farmland(tile):
				farmland_near += 1

	var field_size: Vector2i = BuildingPlacement.new().get_building_size(BuildingPlacement.BUILDING_FARM)
	var field_tiles: int = field_size.x * field_size.y
	var fields_room: int = farmland_near / field_tiles
	# A day's food feeds PEOPLE_FED_PER_FOOD people (HouseholdEconomy.get_daily_need).
	var fed: float = float(EconomyBalance.PEOPLE_FED_PER_FOOD)
	var farms_needed: int = ceili(float(people) / fed / EconomyBalance.FARM_FOOD_PER_DAY)
	# One fisher per FISHER_FULL_WATER_TILES of water, or hunter per HUNTER_FULL_WOODS_TILES of woods,
	# takes the most the stock sustains (EconomyBalance, fish and game stocks).
	var fishers: int = water_near / EconomyBalance.FISHER_FULL_WATER_TILES
	var hunters: int = woods_near / EconomyBalance.HUNTER_FULL_WOODS_TILES
	var people_fed_near: float = fed * (fields_room * EconomyBalance.FARM_FOOD_PER_DAY + fishers * EconomyBalance.FISHER_FOOD_PER_DAY + hunters * EconomyBalance.HUNTER_FOOD_PER_DAY)

	# What the wild feeds for good. The first years give nearly twice this, while the stocks are still full.
	var fish_people: float = fed * fishers * EconomyBalance.FISHER_FOOD_PER_DAY * TownLand.get_lasting_stock(EconomyBalance.FISH_GROWTH_PER_YEAR)
	var game_people: float = fed * hunters * EconomyBalance.HUNTER_FOOD_PER_DAY * TownLand.get_lasting_stock(EconomyBalance.GAME_GROWTH_PER_YEAR)

	var assessment: Dictionary = {
		"people": people,
		"family_size": family_size,
		"cold_seasons": cold_seasons,
		"fuel_per_year": fuel_per_year,
		"timber_near": timber_near,
		# Years of the founders' hearth wood standing near the heart; -1 where no hearth burns.
		"fuel_years": float(timber_near) / fuel_per_year if fuel_per_year > 0.0 else -1.0,
		"farmland_near": farmland_near,
		"field_tiles": field_tiles,
		"fields_room": fields_room,
		"farms_needed": farms_needed,
		"field_families": EconomyBalance.FARM_FOOD_PER_DAY * fed / family_size,
		"water_near": water_near,
		"drinking_near": drinking_near,
		"fishers": fishers,
		"fish_people": fish_people,
		"woods_near": woods_near,
		"hunters": hunters,
		"game_people": game_people,
		"field_people": fed * fields_room * EconomyBalance.FARM_FOOD_PER_DAY,
		"people_fed_near": people_fed_near,
		"pasture_near": pasture_near,
		"folds": pasture_near / EconomyBalance.HERDER_FULL_PASTURE_TILES,
		"stone_tiles": stone_tiles,
		"limestone_tiles": limestone_tiles,
		"clay_tiles": clay_tiles,
		"water_tiles": water_tiles,
		"woods_tiles": woods_tiles,
	}
	assessment["hardship"] = get_hardship(assessment)
	return assessment

# How cold a season is at a site of this temperature, 0 (no heating) to 1, as TownFuel.get_coldness.
static func get_coldness(temperature: float, season: int) -> float:
	var warmth: float = clampf(temperature + EconomyBalance.SEASON_TEMPERATURE_OFFSET[season], 0.0, 1.0)
	return clampf((EconomyBalance.HEATING_BELOW_TEMPERATURE - warmth) / EconomyBalance.HEATING_BELOW_TEMPERATURE, 0.0, 1.0)

# "fuel", "food", or "" when neither is tight: the tighter of the two against its threshold.
static func get_hardship(assessment: Dictionary) -> String:
	var fuel_years: float = float(assessment["fuel_years"])
	var fuel_margin: float = fuel_years / FUEL_SHORT_YEARS if fuel_years >= 0.0 else INF
	var people: int = int(assessment["people"])
	var food_margin: float = float(assessment["people_fed_near"]) / float(people) / FOOD_TIGHT_RATIO if people > 0 else INF
	if fuel_margin >= 1.0 and food_margin >= 1.0:
		return ""
	return "fuel" if fuel_margin <= food_margin else "food"

# Little to burn and little to eat at once: land that has killed every town tried on it.
static func is_deadly(assessment: Dictionary) -> bool:
	var fuel_years: float = float(assessment["fuel_years"])
	return fuel_years >= 0.0 and fuel_years < FUEL_DEADLY_YEARS and float(assessment["people_fed_near"]) < FOOD_TIGHT_RATIO * float(assessment["people"])

static func get_meaning_lines(assessment: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for entry: Dictionary in get_meaning_entries(assessment):
		lines.append(str(entry["text"]))
	return lines

# How long each kind of line holds its place in a window too short for them all: the lowest rank
# gives way first (the comparison, then wild food), fuel and food last.
const RANK_COMPARISON: int = 0
const RANK_WILD_FOOD: int = 1
const RANK_LACKS: int = 2
const RANK_INVITES: int = 3
const RANK_HARDSHIP: int = 4
const RANK_FOOD: int = 5
const RANK_FUEL: int = 6
const RANK_DEADLY: int = 7

# The meaning lines in reading order, each {"text", "rank"}; with `previous`, the comparison last.
static func get_meaning_entries(assessment: Dictionary, previous: Dictionary = {}) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	entries.append({"text": _fuel_text(assessment), "rank": RANK_FUEL})
	entries.append({"text": _food_text(assessment), "rank": RANK_FOOD})
	entries.append({"text": _wild_food_text(assessment), "rank": RANK_WILD_FOOD})
	var invites: Array[String] = []
	var lacks: Array[String] = []
	var stone: bool = int(assessment["stone_tiles"]) > 0
	var clay: bool = int(assessment["clay_tiles"]) > 0
	if stone:
		invites.append("quarries and stone homes, which need less firewood")
		if int(assessment["limestone_tiles"]) > 0:
			invites.append("lime from the limestone")
	if clay:
		invites.append("bricks from the clay")
	if int(assessment["folds"]) > 0:
		var folds: int = int(assessment["folds"])
		invites.append("wool for clothing (pasture for %d fold%s)" % [folds, "" if folds == 1 else "s"])
	else:
		lacks.append("Little pasture: little wool")
	if not stone and not clay:
		lacks.push_front("No stone or clay: homes of timber or earth")
	elif not stone:
		lacks.push_front("No stone: homes of timber, earth or brick")
	elif not clay:
		lacks.push_front("No clay: no bricks")
	if not invites.is_empty():
		entries.append({"text": "The land invites " + "; ".join(invites) + ".", "rank": RANK_INVITES})
	# URB1a2: where families fetch their water (TownWater; under urb1_water the walk costs their day).
	if is_water_far(assessment):
		lacks.append("No drinking water within %d tiles of the heart: families walk to it until they dig a well, which they do themselves when the walk grows long" % int(NEAR_HEART_TILES))
	if not lacks.is_empty():
		entries.append({"text": ". ".join(lacks) + ".", "rank": RANK_LACKS})
	# Deadly land says so first, and is never the line a short window drops.
	if is_deadly(assessment):
		entries.push_front({"text": _hardship_text(assessment), "rank": RANK_DEADLY})
	else:
		entries.append({"text": _hardship_text(assessment), "rank": RANK_HARDSHIP})
	for line: String in get_comparison_lines(assessment, previous):
		entries.append({"text": line, "rank": RANK_COMPARISON})
	return entries

static func _fuel_text(assessment: Dictionary) -> String:
	var seasons: Array = assessment["cold_seasons"]
	var timber: int = int(assessment["timber_near"])
	if seasons.is_empty():
		if timber == 0:
			return "Mild winters: hearths need no firewood, and no woods stand near the heart."
		return "Mild winters: hearths need no firewood; the woods near the heart hold about %s timber." % TownLenses.thousands(timber)
	# Winter is always the first season to need heating (SEASON_TEMPERATURE_OFFSET), spring and autumn
	# next together, summer last.
	var winters: String = "Winters need firewood"
	if seasons.size() == 4:
		winters = "Cold all year"
	elif seasons.size() > 1:
		winters = "Long winters, autumn to spring"
	var text: String = "%s: the founders' hearths burn about %s wood a year; " % [winters, TownLenses.thousands(roundi(float(assessment["fuel_per_year"])))]
	if timber == 0:
		return text + "no woods stand near the heart."
	return text + "the woods near the heart hold %s of it." % _years(float(assessment["fuel_years"]))

static func _years(years: float) -> String:
	if years < 1.0:
		return "under a year"
	var whole: int = roundi(years)
	return "about %d year%s" % [whole, "" if whole == 1 else "s"]

static func _families(families: float) -> String:
	var whole: int = maxi(1, roundi(families))
	return "about %s famil%s" % ["one" if whole == 1 else ("two" if whole == 2 else str(whole)), "y" if whole == 1 else "ies"]

static func _food_text(assessment: Dictionary) -> String:
	var room: int = int(assessment["fields_room"])
	var needed: int = int(assessment["farms_needed"])
	if room == 0:
		return "Food: no room for a field near the heart; the founders need %d, so food must come from farther off or the wild." % needed
	# Open farmland lies in patches that don't all pack into whole fields: an upper bound.
	return "Food: farmland near the heart for at most about %d field%s; the founders need %d (a field feeds %s)." % [room, "" if room == 1 else "s", needed, _families(float(assessment["field_families"]))]

static func _wild_food_text(assessment: Dictionary) -> String:
	var parts: Array[String] = []
	var fishers: int = int(assessment["fishers"])
	var hunters: int = int(assessment["hunters"])
	if fishers > 0:
		parts.append("fishing water by the heart for up to %d fisher%s, enough for about %d people year after year" % [fishers, "" if fishers == 1 else "s", roundi(float(assessment["fish_people"]))])
	elif int(assessment["water_near"]) > 0:
		parts.append("a little water by the heart, short of a fisher's full catch")
	elif int(assessment["water_tiles"]) > 0:
		parts.append("fishing water only farther than %d tiles from the heart" % int(NEAR_HEART_TILES))
	if hunters > 0:
		parts.append("game near the heart for up to %d hunter%s, enough for about %d people year after year" % [hunters, "" if hunters == 1 else "s", roundi(float(assessment["game_people"]))])
	elif int(assessment["woods_tiles"]) >= EconomyBalance.HUNTER_FULL_WOODS_TILES:
		parts.append("game only farther out")
	if parts.is_empty():
		return "No fishing water or hunting woods on this land."
	var text: String = "; ".join(parts)
	return text.substr(0, 1).to_upper() + text.substr(1) + "."

static func _hardship_text(assessment: Dictionary) -> String:
	if is_deadly(assessment):
		return "A town is likely to die here. There is little to burn and little to eat: the woods near the heart hold %s of firewood, and the land there may feed about %d people." % [_years(float(assessment["fuel_years"])), roundi(float(assessment["people_fed_near"]))]
	match str(assessment["hardship"]):
		"fuel":
			if int(assessment["timber_near"]) == 0:
				return "Likely first hardship: firewood. No woods stand near the heart to burn."
			return "Likely first hardship: firewood. The woods near the heart may be burnt through in %s." % _years(float(assessment["fuel_years"]))
		"food":
			return "Likely first hardship: hunger. The land near the heart may feed only about %d people, the founders being %d." % [roundi(float(assessment["people_fed_near"])), int(assessment["people"])]
	if is_water_far(assessment):
		return "Nothing in the land threatens the first year. The walk for water is the first thing to put right."
	return "No early hardship stands out in the land."

static func is_water_far(assessment: Dictionary) -> bool:
	return water_time_on and int(assessment.get("drinking_near", 1)) == 0

# The one thing to know about a site before settling it: {"icon", "title", "text", "grave"}, from the same reckoning as
# the lines above. "grave" where it can kill the town, not only cost it time.
static func get_first_concern(assessment: Dictionary) -> Dictionary:
	if is_deadly(assessment):
		return {"icon": "snow", "title": "A town is likely to die here", "text": "Little to burn and little to eat. The woods by the heart hold %s of firewood, and the land may feed %d people." % [_years(float(assessment["fuel_years"])), roundi(float(assessment["people_fed_near"]))], "grave": true}
	match str(assessment["hardship"]):
		"fuel":
			return {"icon": "logs", "title": "First hardship: firewood", "text": "No woods stand near the heart to burn." if int(assessment["timber_near"]) == 0 else "The woods by the heart may be burnt through in %s." % _years(float(assessment["fuel_years"])), "grave": true}
		"food":
			return {"icon": "wheat", "title": "First hardship: hunger", "text": "The land by the heart may feed about %d people. The founders are %d." % [roundi(float(assessment["people_fed_near"])), int(assessment["people"])], "grave": true}
	if is_water_far(assessment):
		return {"icon": "well", "title": "First task: water", "text": "%s Carrying it costs families part of each day; they dig a well of their own accord once the walk grows long." % ("The water by the heart is salt." if int(assessment["water_near"]) > 0 else "The nearest is over %d tiles from the heart." % int(NEAR_HEART_TILES) if int(assessment["water_tiles"]) > 0 else "Any there is lies at the edge of the town's land or beyond it."), "grave": false}
	return {"icon": "field", "title": "A kind first year", "text": "Food, firewood and water are all within reach of the heart.", "grave": false}

# Short differences from the last site surveyed (an empty `previous`: none).
static func get_comparison_lines(assessment: Dictionary, previous: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if previous.is_empty():
		return lines
	var parts: Array[String] = []
	var colder: int = (assessment["cold_seasons"] as Array).size() - (previous["cold_seasons"] as Array).size()
	if colder != 0:
		parts.append("longer winters" if colder > 0 else "milder winters")
	var farmland: int = int(assessment["farmland_near"]) - int(previous["farmland_near"])
	if absi(farmland) >= int(assessment["field_tiles"]):
		parts.append("%s farmland (%s tiles)" % ["more" if farmland > 0 else "less", _signed(farmland)])
	# Each site draws its own founders: the last site's woods are judged by this site's head count, so
	# the difference is the land's and the climate's, not the families'.
	var years: float = float(assessment["fuel_years"])
	var previous_years: float = -1.0
	var previous_people: int = int(previous["people"])
	if float(previous["fuel_years"]) >= 0.0 and previous_people > 0 and int(assessment["people"]) > 0:
		previous_years = float(previous["fuel_years"]) * float(previous_people) / float(assessment["people"])
	if years >= 0.0 and previous_years >= 0.0:
		var change: int = roundi(years - previous_years)
		if change != 0:
			parts.append("%s woods (%s years of fuel)" % ["more" if change > 0 else "fewer", _signed(change)])
	else:
		var timber: int = int(assessment["timber_near"]) - int(previous["timber_near"])
		if absi(timber) >= EconomyBalance.TIMBER_PER_TILE:
			parts.append("%s woods (%s timber)" % ["more" if timber > 0 else "fewer", _signed(timber)])
	var fishers: int = int(assessment["fishers"]) - int(previous["fishers"])
	if fishers != 0:
		parts.append("%s fishing water (%s fishers)" % ["more" if fishers > 0 else "less", _signed(fishers)])
	for kind: Array in [["stone_tiles", "stone"], ["clay_tiles", "clay"]]:
		var here: bool = int(assessment[kind[0]]) > 0
		if here != (int(previous[kind[0]]) > 0):
			parts.append(("%s here" if here else "no %s") % kind[1])
	if parts.is_empty():
		lines.append("Against the last site: much the same land.")
	else:
		lines.append("Against the last site: " + ", ".join(parts) + ".")
	return lines

static func _signed(value: int) -> String:
	return ("+" if value > 0 else "-") + TownLenses.thousands(absi(value))
