class_name TownShocks
extends RefCounted

# What the restless ground does to a town (docs/PERILS.md; owner, 2026-12-31: "go and get all of this in game"): the quakes, waves, fires
# and ash that RestlessGround and TroubledCountry say are coming, and Perils brings in their season.
#
# - A tremor does nothing, but says what kind of ground this is some years ahead.
# - A quake or an eruption breaks workplaces, which then make less until they are mended, hurts people in their homes, and
#   spoils stores. A great wave takes more of the stores.
# - Ash smothers the season's crops, and feeds the fields for two years after.
# - A wildfire burns a stretch of the woods, which grow back as woods do.
# None of it takes the food a town needs for its next month (as with a raid): no shock alone ends a town.
#
# The town answers once: mend it together from the common store, or leave it to each family. What was broken and isn't mended
# is mended with tools, in time, as worn workplaces are.
#
# On City.perils, so saved with it: "shock" {} or {"day", "kind", "felt", "why", "works" [building ids], "homes", "hurt",
# "lost" {good: amount}, "answer"}, and "ash" {} or {"season", "felt"}.

const WILDFIRE: String = "wildfire"
const MEND: String = "mend"
const LEAVE: String = "leave"
const TITLES: Dictionary = {
	RestlessGround.TREMOR: "The ground trembled", RestlessGround.QUAKE: "An earthquake", RestlessGround.WAVE: "A great wave",
	RestlessGround.ERUPTION: "The mountain burns", RestlessGround.ASH: "Ash is falling", WILDFIRE: "The woods are burning",
}
const TOLD: Dictionary = {
	RestlessGround.TREMOR: "Pots rattled and the dogs howled, and nothing fell. Where the ground trembles it may one day do worse.",
	RestlessGround.QUAKE: "The ground heaved. Walls are cracked, and some roofs are down.",
	RestlessGround.WAVE: "The sea drew back, and then it came in over everything that stood low.",
	RestlessGround.ERUPTION: "Fire and stones came down out of the sky.",
	RestlessGround.ASH: "It lies grey on the fields and the roofs. The old people say the grain is better for it, afterwards.",
	WILDFIRE: "A dry wood and one spark. By morning a stretch of it was gone.",
}

static func make_rng(city: City, kind: String, felt: float) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.perils["seed"]), city.construction.day, kind, felt, "shock"])
	return rng

static func get_shock(city: City) -> Dictionary:
	return city.perils.get("shock", {})

# `felt`: 0 to 3 (RestlessGround.get_shocks).
static func strike(city: City, kind: String, felt: float, why: String) -> void:
	var rng: RandomNumberGenerator = make_rng(city, kind, felt)
	var shock: Dictionary = {"day": city.construction.day, "kind": kind, "felt": felt, "why": why, "works": [], "homes": 0, "hurt": 0, "lost": {}, "answer": ""}
	var breaks: float = float(EconomyBalance.SHOCK_BREAKS.get(kind, 0.0)) * felt
	# What the quake broke its wave can't break again the same day: mending gives back what was lost, once.
	var before: Dictionary = get_shock(city)
	var is_second: bool = not before.is_empty() and int(before["day"]) == city.construction.day and str(before["answer"]) == ""
	for building: Building in city.buildings:
		if rng.randf() >= breaks * (LocalMaterials.get_shaken(city, building) if kind == RestlessGround.QUAKE else 1.0):
			continue
		if building.needs_maintenance():
			if is_second and (before["works"] as Array).has(building.id):
				continue
			building.maintenance_level = maxi(0, building.maintenance_level - EconomyBalance.SHOCK_WEAR)
			shock["works"].append(building.id)
		elif building.is_house():
			shock["homes"] += 1
			for household: Household in city.households:
				if household.house_building_id == building.id:
					shock["hurt"] += hurt(household, felt, rng)
	var share: float = minf(0.5, float(EconomyBalance.SHOCK_SPOILS.get(kind, 0.0)) * felt)
	if share > 0.0:
		shock["lost"] = city.defense.take_loot(share, -1, "spoiled")
	match kind:
		RestlessGround.ASH, RestlessGround.ERUPTION:
			city.perils["ash"] = {"season": int(city.perils["season"]), "felt": felt}
		WILDFIRE:
			shock["burnt"] = burn_woods(city, rng)
	# A wood too small to burn is no news.
	if kind == WILDFIRE and int(shock["burnt"]) == 0:
		return
	if is_second:
		add_shock(before, shock)
	elif can_be_mended(shock) or not can_answer(city):
		city.perils["shock"] = shock
	if kind != RestlessGround.TREMOR:
		city.settlement.record("%s_%d" % [kind, city.construction.day], "%s: %s" % [TITLES[kind], why])
		city.update_worker_counts()

# A quake under the sea and the wave it sends come together: one trouble, told and mended as one, by the name of the worse.
static func add_shock(to: Dictionary, more: Dictionary) -> void:
	for id: int in more["works"]:
		if not (to["works"] as Array).has(id):
			to["works"].append(id)
	for count: String in ["homes", "hurt"]:
		to[count] = int(to[count]) + int(more[count])
	for good: String in more["lost"]:
		to["lost"][good] = int(to["lost"].get(good, 0)) + int(more["lost"][good])
	if more["kind"] != RestlessGround.TREMOR and (to["kind"] == RestlessGround.TREMOR or float(more["felt"]) > float(to["felt"])):
		to.merge({"kind": more["kind"], "felt": more["felt"], "why": more["why"]}, true)

static func can_be_mended(shock: Dictionary) -> bool:
	return not (shock["works"] as Array).is_empty() or int(shock["homes"]) > 0

static func hurt(household: Household, felt: float, rng: RandomNumberGenerator) -> int:
	if rng.randf() >= EconomyBalance.SHOCK_HURTS * felt:
		return 0
	var severe: bool = rng.randf() < EconomyBalance.SHOCK_SEVERE * felt
	household.wounds.append({"days": EconomyBalance.WOUND_SEVERE_DAYS if severe else EconomyBalance.WOUND_LIGHT_DAYS, "severe": severe, "grown_child": WarWounds.sends_grown_child(household)})
	return 1

# The trees of one stretch of wood, where the most of it lies close. How many tiles burned.
static func burn_woods(city: City, rng: RandomNumberGenerator) -> int:
	if not city.woodland.has_map() or city.local_map.is_empty():
		return 0
	var reach: int = EconomyBalance.WILDFIRE_REACH
	var side: Vector2i = Vector2i((city.local_map[0] as Array).size(), city.local_map.size())
	var most: Array[Vector2i] = []
	var middle: Vector2i = Vector2i.ZERO
	for _look: int in range(12):
		var at: Vector2i = Vector2i(rng.randi_range(0, side.x - 1), rng.randi_range(0, side.y - 1))
		var wooded: Array[Vector2i] = city.woodland.get_wooded_in_rect(Rect2i(at - Vector2i(reach, reach), Vector2i(reach, reach) * 2).intersection(Rect2i(Vector2i.ZERO, side)))
		if wooded.size() > most.size():
			most = wooded
			middle = at
	var burnt: int = 0
	for tile: Vector2i in most:
		if Vector2(tile - middle).length() <= reach * lerpf(0.75, 1.0, rng.randf()) and not city.woodland.is_protected(tile):
			city.woodland.fell(tile)
			burnt += 1
	# As every felling does: routes, hunting and the map read the woods by these.
	if burnt > 0:
		city.woodland.land_version += 1
		city.logistics.mark_layout_changed()
	return burnt

# What ash makes of a crop: less while it falls, more for two years after.
static func get_crop(city: City) -> float:
	var ash: Dictionary = city.perils.get("ash", {})
	if ash.is_empty():
		return 1.0
	var since: int = int(city.perils["season"]) - int(ash["season"])
	if since == 0:
		return maxf(EconomyBalance.ASH_SMOTHERS_MOST, 1.0 - EconomyBalance.ASH_SMOTHERS * float(ash["felt"]))
	return 1.0 + EconomyBalance.ASH_FEEDS if since <= EconomyBalance.ASH_FEEDS_SEASONS else 1.0

# --- The town's answer --------------------------------------------------------------------------------------------------

static func can_answer(city: City) -> bool:
	var shock: Dictionary = get_shock(city)
	return not shock.is_empty() and shock["answer"] == "" and can_be_mended(shock) and city.construction.day - int(shock["day"]) < EconomyBalance.SHOCK_ANSWER_DAYS

static func get_cost(city: City) -> int:
	var shock: Dictionary = get_shock(city)
	return (shock["works"] as Array).size() * EconomyBalance.SHOCK_MEND_WORK + int(shock["homes"]) * EconomyBalance.SHOCK_MEND_HOME

static func act(city: City, option: Dictionary) -> void:
	var answer: String = str(option.get("do", ""))
	if not can_answer(city) or not [MEND, LEAVE].has(answer) or (answer == MEND and TownLedger.get_community(city, "wood") < get_cost(city)):
		return
	var shock: Dictionary = get_shock(city)
	if answer == MEND:
		city.remove_resource("wood", get_cost(city), "mending")
		for building: Building in city.buildings:
			if (shock["works"] as Array).has(building.id):
				building.maintenance_level = mini(100, building.maintenance_level + EconomyBalance.SHOCK_WEAR)
	shock["answer"] = answer
	for household: Household in city.households:
		var by: float = TownWeather.get_feeling(household, EconomyBalance.WEATHER_FELT[TownWeather.SAVE_CROPS if answer == MEND else TownWeather.LEAVE])
		if by != 0.0:
			city.social.adjust_trust(household, by, "the town mended what was broken together" if answer == MEND else "the leaders left each family to mend its own")

# --- What the player reads ------------------------------------------------------------------------------------------------

static func describe_harm(shock: Dictionary) -> String:
	var harm: Array[String] = []
	var works: int = (shock["works"] as Array).size()
	if works > 0:
		harm.append("%d workplace%s broken" % [works, "" if works == 1 else "s"])
	if int(shock["homes"]) > 0:
		harm.append("%d home%s damaged" % [int(shock["homes"]), "" if int(shock["homes"]) == 1 else "s"])
	if int(shock["hurt"]) > 0:
		harm.append("%d hurt" % int(shock["hurt"]))
	if not (shock["lost"] as Dictionary).is_empty():
		harm.append("%s lost from the stores" % TownDefense.list_loot(shock["lost"]))
	return ", ".join(harm)

# As TownWeather.get_cards.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	var shock: Dictionary = get_shock(city)
	if shock.is_empty() or city.construction.day - int(shock["day"]) > EconomyBalance.SHOCK_CARD_DAYS and not can_answer(city):
		return cards
	var lines: Array = ["%s %s." % [TOLD[shock["kind"]], str(shock["why"]).left(1).to_upper() + str(shock["why"]).substr(1)]]
	var harm: String = describe_harm(shock)
	if harm != "":
		lines.append(harm.left(1).to_upper() + harm.substr(1) + ".")
	var crop: float = get_crop(city)
	if crop != 1.0:
		lines.append("Fields bring in %d%% %s for it." % [roundi(absf(crop - 1.0) * 100.0), "less this season" if crop < 1.0 else "more"])
	var buttons: Array = []
	if can_answer(city):
		var cost: int = get_cost(city)
		var has: int = TownLedger.get_community(city, "wood")
		lines.append("Mend it together: %d wood from the common store%s, and the workplaces are whole again at once; %s." % [cost, "" if has >= cost else ", which has only %d" % has, TownWeather.describe_feeling(city, TownWeather.SAVE_CROPS)])
		if has >= cost:
			buttons.append({"text": "Mend it together", "action": {"action": "shock", "do": MEND}})
		lines.append("Leave it to each family: broken workplaces make less until their keepers have the tools to mend them; %s." % TownWeather.describe_feeling(city, TownWeather.LEAVE))
		buttons.append({"text": "Leave it to each family", "action": {"action": "shock", "do": LEAVE}})
	cards.append({"title": TITLES[shock["kind"]], "lines": lines, "buttons": buttons, "alert": not buttons.is_empty()})
	return cards
