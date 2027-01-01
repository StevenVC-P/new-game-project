class_name TownCharter
extends RefCounted

# What the town was founded for (docs/DEFINITION_OF_DONE.md, No two games alike; numbers in EconomyBalance, Charter).
# In their first season the founders put aims to the leader, in their own words: one that comes from why they left
# home, the others from what most of them believe. The leader swears two or three. Each year's end asks of each whether
# the town lived by it. Nothing is unlocked or won: families trust a town that keeps its word and not one that doesn't,
# those who care about an aim most of all, and word of an aim long kept brings people.
#
# An aim broken three years running is a dead letter: strike it out, or swear to it again and be held to it harder.
# Each generation the children of those who swore may add a line of their own.
#
# On City.charter, {} when off: {"aims": [{"id", "since" (day), "kept", "broken" (years running), "last" (KEPT, BROKEN
# or ""), "resworn"}], "sworn" (day, -1 before), "creed" (the belief commonest at the founding), "start" (figures the
# year is judged against), "struck": [ids], "asked" (day a new line was last raised), "lines" (last year's telling)}.

const KEPT: String = "kept"
const BROKEN: String = "broken"

# "words": the vow. "means": what it is judged by. "felt": who cares, by a strength of each value.
const AIMS: Dictionary = {
	"our_ways": {"words": "Our children will hold to what we hold.", "means": "Six families in ten hold the founders' first belief.",
		"felt": {"devout": 0.3, "traditionalist": 0.4, "ancestral": 0.4, "insular": 0.3, "clannish": 0.3, "elder_reverence": 0.2, "reformist": -0.3, "cosmopolitan": -0.4, "youth_ascendant": -0.2}},
	"open_gate": {"words": "No one who asks to stay will be sent away.", "means": "No family is turned away in the year.",
		"felt": {"welcoming": 0.5, "charitable": 0.3, "cosmopolitan": 0.2, "sharing": 0.1, "clannish": -0.4, "insular": -0.4}},
	"no_landlord": {"words": "No one here will work in another's shop.", "means": "No workshop is let to another family.",
		"felt": {"egalitarian": 0.4, "self_governing": 0.3, "self_reliant": 0.2, "landholding": 0.1, "hierarchical": -0.4, "acquisitive": -0.3}},
	"light_hand": {"words": "What a family makes is its own.", "means": "The community takes no more than four parts in ten, and levies nothing.",
		"felt": {"private_holdings": 0.4, "self_governing": 0.3, "acquisitive": 0.2, "free_spirited": 0.2, "common_stores": -0.4, "deferential": -0.2}},
	"none_want": {"words": "No one will go hungry while there is bread in the town.", "means": "No one dies of want, and families go hungry less than one day in fifty.",
		"felt": {"sharing": 0.4, "charitable": 0.3, "common_stores": 0.3, "communal_labor": 0.2, "each_to_their_own": -0.3, "self_reliant": -0.1}},
	"our_craft": {"words": "Our work will be known by its maker.", "means": "Two families or more are masters of one craft.",
		"felt": {"keepers_of_craft": 0.4, "perfectionist": 0.3, "teachers": 0.2, "proud": 0.2, "hands_on": 0.1, "expedient": -0.3}},
	"many_trades": {"words": "Whatever a town needs, someone here will make.", "means": "The town works at more trades as it ages: four at first, twelve in the end.",
		"felt": {"coin_minded": 0.3, "cosmopolitan": 0.2, "curious": 0.3, "industrious": 0.2, "town_loving": 0.2, "simple_living": -0.3, "open_country": -0.2}},
	"full_store": {"words": "Winter will never find us empty.", "means": "Sixty days' food is left when spring comes.",
		"felt": {"cautious": 0.4, "thrifty": 0.4, "steady": 0.2, "omen_watchers": 0.1, "daring": -0.3, "lavish": -0.3}},
	"own_roof": {"words": "Every family under a roof of its own.", "means": "No family is without a house at the year's end.",
		"felt": {"hearth_proud": 0.3, "landholding": 0.3, "rooted": 0.2, "many_children": 0.2, "wanderlust": -0.2}},
	"ready": {"words": "Whoever comes for us will find us standing.", "means": "A family in three is trained to fight.",
		"felt": {"martial": 0.4, "defenders": 0.4, "honor_bound": 0.2, "conquerors": 0.2, "peaceable": -0.4}},
	"growing": {"words": "This will be a town they have heard of.", "means": "The town has a twentieth more people than the year before.",
		"felt": {"daring": 0.3, "hopeful": 0.3, "monument_makers": 0.3, "proud": 0.2, "conquerors": 0.2, "simple_living": -0.4, "open_country": -0.3}},
	"no_one_driven": {"words": "No one will have to leave a home again.", "means": "No family gives up and goes in the year.",
		"felt": {"close_knit": 0.4, "rooted": 0.3, "peaceable": 0.2, "communal_labor": 0.2, "leave_the_nest": -0.3}},
	"woods": {"words": "The woods will still be here for our grandchildren.", "means": "Half the timber that stood around the town at the founding still stands.",
		"felt": {"forest": 0.3, "open_country": 0.3, "old_ways": 0.2, "ancestral": 0.1, "simple_living": 0.2, "expedient": -0.2, "industrious": -0.1}},
}

# The aim each company carries from why it left.
const OF_COMPANY: Dictionary = {
	"dissenters": "our_ways", "pilgrims": "open_gate", "old_rites": "our_ways", "levellers": "no_landlord", "broken_guild": "our_craft",
	"drowned_pit": "none_want", "ruined_merchants": "many_trades", "silted_harbour": "full_store", "evicted_tenants": "own_roof",
	"disbanded_soldiers": "ready", "younger_children": "growing", "burned_valley": "no_one_driven",
}

static func is_on(city: City) -> bool:
	return not city.charter.is_empty()

static func turn_on(city: City) -> void:
	if not is_on(city):
		city.charter = {"aims": [], "sworn": -1, "creed": "", "start": {}, "struck": [], "asked": 0, "lines": []}

static func get_aims(city: City) -> Array:
	return city.charter.get("aims", [])

static func get_aim(city: City, id: String) -> Dictionary:
	for aim: Dictionary in get_aims(city):
		if str(aim["id"]) == id:
			return aim
	return {}

static func is_sworn(city: City) -> bool:
	return int(city.charter.get("sworn", -1)) >= 0

static func get_feeling(household: Household, id: String) -> float:
	return TownTenure.get_lean(household, AIMS[id]["felt"])

# How the families together feel about an aim.
static func get_support(city: City, id: String) -> float:
	return city.households.reduce(func(sum: float, household: Household) -> float: return sum + get_feeling(household, id), 0.0) / maxf(1.0, city.households.size())

# What the families would put to the leader now: the company's own first while the founders live, then what they feel
# most for. Aims already held or struck out aren't raised.
static func get_offers(city: City, most: int = EconomyBalance.CHARTER_OFFERS) -> Array[String]:
	var offers: Array[String] = []
	var own: String = str(OF_COMPANY.get(str(city.founding_company.get("kind", "")), ""))
	if own != "" and not is_sworn(city):
		offers.append(own)
	# Until it is sworn a chosen aim stays on offer in its place, ticked: the list must not move under the player's hand.
	var rest: Array = AIMS.keys().filter(func(id: String) -> bool: return id != own and (not is_sworn(city) or get_aim(city, id).is_empty()) and not (city.charter["struck"] as Array).has(id))
	var support: Dictionary = {}
	for id: String in rest:
		support[id] = get_support(city, id)
	rest.sort_custom(func(a: String, b: String) -> bool: return a < b if is_equal_approx(support[a], support[b]) else float(support[a]) > float(support[b]))
	for id: String in rest:
		if offers.size() < most:
			offers.append(id)
	return offers

# --- Swearing ----------------------------------------------------------------------------------------------

static func add_aim(city: City, id: String) -> void:
	get_aims(city).append({"id": id, "since": city.construction.day, "kept": 0, "broken": 0, "last": "", "resworn": false})

static func choose(city: City, id: String) -> void:
	if is_sworn(city) or not AIMS.has(id):
		return
	var aim: Dictionary = get_aim(city, id)
	if not aim.is_empty():
		get_aims(city).erase(aim)
	elif get_aims(city).size() < EconomyBalance.CHARTER_MOST_AT_FIRST and get_offers(city).has(id):
		add_aim(city, id)

static func swear(city: City, by_leader: bool = true) -> void:
	if is_sworn(city) or city.households.is_empty():
		return
	# Sworn on the first morning, before a day has turned.
	remember_creed(city)
	for id: String in get_offers(city):
		if get_aims(city).size() < EconomyBalance.CHARTER_LEAST:
			if get_aim(city, id).is_empty():
				add_aim(city, id)
	city.charter["sworn"] = city.construction.day
	city.charter["asked"] = city.construction.day
	city.charter["start"] = take_figures(city)
	var vows: PackedStringArray = []
	for aim: Dictionary in get_aims(city):
		aim["since"] = city.construction.day
		vows.append(str(AIMS[aim["id"]]["words"]))
		if by_leader:
			feel(city, str(aim["id"]), EconomyBalance.CHARTER_SWORN, 0.0, "what the town swore to")
	city.settlement.record("charter", "%s swore their charter: %s" % ["The founders" if by_leader else "Unled, the founders", " ".join(vows)])

# Those who care about an aim feel what becomes of it; the rest a little (`others`).
# A town older than the player's hand on it (TakenTown) already lives by what its families feel most for.
static func hold_already(city: City) -> void:
	if not is_on(city) or is_sworn(city) or city.households.is_empty():
		return
	remember_creed(city)
	for id: String in get_offers(city, EconomyBalance.CHARTER_LEAST):
		add_aim(city, id)
	city.charter["sworn"] = city.construction.day
	city.charter["asked"] = city.construction.day
	city.charter["start"] = take_figures(city)

static func feel(city: City, id: String, by: float, others: float, why: String) -> void:
	for household: Household in city.households:
		var feeling: float = get_feeling(household, id)
		var amount: float = by * minf(EconomyBalance.CHARTER_FEELS_MOST, feeling) if feeling > 0.0 else (others if feeling == 0.0 else 0.0)
		if amount != 0.0:
			city.social.adjust_trust(household, amount, why)

# --- The year ----------------------------------------------------------------------------------------------

static func take_figures(city: City) -> Dictionary:
	return {
		"day": city.construction.day, "people": TownQuarters.get_town_people(city), "left": int(city.resources.get("departed_households", 0)),
		"turned_away": int(city.resources.get("turned_away_households", 0)), "short": int(city.influence.household_short_days),
		"deaths": city.hardship_deaths.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0),
		"stood": int((city.charter.get("start", {}) as Dictionary).get("stood", count_timber(city))), "levies": count_levies(city),
	}

# What stands round the first store. Counted from the woodcutters' own places, as it once was, half the forest went
# whenever one of them stopped work, and the families were told their charter was broken.
static func count_timber(city: City) -> int:
	if not city.woodland.has_map():
		return 0
	var heart: Vector2i = city.logistics.stockpile_tile
	var timber: int = 0
	for y: int in range(heart.y - EconomyBalance.CHARTER_WOODS_REACH, heart.y + EconomyBalance.CHARTER_WOODS_REACH + 1):
		for x: int in range(heart.x - EconomyBalance.CHARTER_WOODS_REACH, heart.x + EconomyBalance.CHARTER_WOODS_REACH + 1):
			if city.woodland.is_wooded(Vector2i(x, y)):
				timber += TownWoodland.get_timber(city.woodland.tile_data(Vector2i(x, y)))
	return timber

static func count_levies(city: City) -> int:
	return CommonCall.count_calls(city, CommonCall.LEVY)

static func get_age(city: City) -> int:
	return city.construction.day / Calendar.DAYS_PER_YEAR

# Before the year turns (City.tick): the founders' first belief is taken down on the first day, an unsworn charter is
# sworn by the families themselves at the season's end, and each aim is judged at the year's.
static func advance_day(city: City) -> void:
	if not is_on(city) or city.households.is_empty():
		return
	remember_creed(city)
	var day: int = city.construction.day
	if not is_sworn(city):
		if day >= EconomyBalance.CHARTER_WAIT_DAYS:
			swear(city, false)
		return
	if day % Calendar.DAYS_PER_YEAR == 0 and day - int(city.charter["start"]["day"]) >= Calendar.DAYS_PER_YEAR / 2:
		judge(city)

static func remember_creed(city: City) -> void:
	if str(city.charter["creed"]) == "":
		city.charter["creed"] = find_creed(city)

static func find_creed(city: City) -> String:
	var kind: String = str(city.founding_company.get("kind", ""))
	if FoundingCompany.KINDS.has(kind):
		return str(FoundingCompany.KINDS[kind]["creed"])
	var counts: Dictionary = CultureValues.count_values(city.households.map(func(household: Household) -> Dictionary: return household.values))
	var best: String = "none"
	for value: String in counts:
		if best == "none" or int(counts[value]) > int(counts[best]) or (int(counts[value]) == int(counts[best]) and value < best):
			best = value
	return best

static func get_target_trades(city: City) -> int:
	return mini(EconomyBalance.CHARTER_TRADES_MOST, EconomyBalance.CHARTER_TRADES_FIRST + get_age(city) / 2)

static func count_trades(city: City) -> int:
	var kinds: Dictionary = {}
	for building: Building in city.buildings:
		if building.assigned_household_id >= 0:
			kinds[BuildingTiers.get_base_type(building.type)] = true
	return kinds.size()

# The craft most families here are masters of: {"craft", "masters"}.
static func get_best_craft(city: City) -> Dictionary:
	var masters: Dictionary = {}
	for household: Household in city.households:
		for trade: String in household.proficiency:
			if trade != Building.BUILDING_FARM and HouseholdEconomy.get_level(household, trade) >= EconomyBalance.CHARTER_MASTER:
				masters[trade] = int(masters.get(trade, 0)) + 1
	var best: Dictionary = {"craft": "", "masters": 0}
	for trade: String in masters:
		if int(masters[trade]) > int(best["masters"]) or (int(masters[trade]) == int(best["masters"]) and trade < str(best["craft"])):
			best = {"craft": trade, "masters": masters[trade]}
	return best

# {"kept", "now"}: whether the town lives by an aim as things stand, and how it stands, in a few words.
static func read(city: City, id: String) -> Dictionary:
	var start: Dictionary = city.charter["start"]
	var families: int = maxi(1, city.households.size())
	match id:
		"our_ways":
			var creed: String = str(city.charter["creed"])
			var holders: int = city.households.filter(func(household: Household) -> bool: return HouseholdCharacter.get_strength(household, creed) > 0).size()
			return {"kept": float(holders) >= 0.6 * families, "now": "%d of %d families are %s" % [holders, families, CultureValues.get_display_name(creed).to_lower()]}
		"open_gate":
			var away: int = int(city.resources.get("turned_away_households", 0)) - int(start.get("turned_away", 0))
			return {"kept": away == 0, "now": "no one turned away" if away == 0 else "%s turned away" % TownPetitions.plural(away, "family", "families")}
		"no_landlord":
			var let: int = int(TownTenure.count(city)["let"])
			return {"kept": let == 0, "now": "none let" if let == 0 else "%s let to other families" % TownPetitions.plural(let, "workshop", "workshops")}
		"light_hand":
			var take: float = TownMood.get_take(city) if TownCompact.is_set(city) else 1.0
			var levies: int = count_levies(city)
			return {"kept": take <= 0.4001 and levies == 0, "now": "the community takes %d in a hundred%s" % [roundi(take * 100.0), "" if levies == 0 else ", and levied %s" % ("once" if levies == 1 else "%d times" % levies)]}
		"none_want":
			var short: int = int(city.influence.household_short_days) - int(start.get("short", 0))
			var days: int = maxi(1, (city.construction.day - int(start.get("day", 0))) * families)
			var dead: int = city.hardship_deaths.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0) - int(start.get("deaths", 0))
			return {"kept": dead == 0 and float(short) / float(days) < 0.02, "now": "%s went hungry%s" % ["no one" if short == 0 else "on %s, someone" % TownPetitions.plural(short, "family's day", "families' days"), "" if dead == 0 else ", and %d died of want" % dead]}
		"our_craft":
			var best: Dictionary = get_best_craft(city)
			return {"kept": int(best["masters"]) >= 2, "now": "no masters yet" if int(best["masters"]) == 0 else "%s at the %s's trade" % [TownPetitions.plural(int(best["masters"]), "master", "masters"), CraftWays.name_craft(best["craft"])]}
		"many_trades":
			return {"kept": count_trades(city) >= get_target_trades(city), "now": "%d trades of the %d it should have by now" % [count_trades(city), get_target_trades(city)]}
		"full_store":
			var left: int = floori(TownRule.get_food_days(city))
			return {"kept": left >= 60, "now": "food for %s" % TownPetitions.plural(left, "day", "days")}
		"own_roof":
			var out: int = city.households.filter(func(household: Household) -> bool: return household.housing_status != Household.RESIDENCE_HOUSED).size()
			return {"kept": out == 0, "now": "all housed" if out == 0 else "%s without a house" % TownPetitions.plural(out, "family", "families")}
		"ready":
			var trained: int = city.households.filter(func(household: Household) -> bool: return MilitarySkill.is_trained(household)).size()
			return {"kept": trained * 3 >= families, "now": "%d of %d families trained" % [trained, families]}
		"growing":
			return {"kept": float(TownQuarters.get_town_people(city)) >= 1.05 * float(start.get("people", 0)), "now": "%d people, from %d" % [TownQuarters.get_town_people(city), int(start.get("people", 0))]}
		"no_one_driven":
			var gone: int = int(city.resources.get("departed_households", 0)) - int(start.get("left", 0))
			return {"kept": gone == 0, "now": "no one has gone" if gone == 0 else "%s gave up and went" % TownPetitions.plural(gone, "family", "families")}
		"woods":
			var stands: int = count_timber(city)
			var stood: int = int(start.get("stood", stands))
			return {"kept": stands * 2 >= stood, "now": "%d of every 100 trees that stood still stand" % roundi(100.0 * float(stands) / maxf(1.0, float(stood)))}
	return {"kept": true, "now": ""}

static func judge(city: City) -> void:
	var lines: Array[String] = []
	for aim: Dictionary in get_aims(city):
		var id: String = str(aim["id"])
		var found: Dictionary = read(city, id)
		var words: String = str(AIMS[id]["words"])
		aim["years"] = int(aim.get("years", 0)) + 1
		aim["held"] = int(aim.get("held", 0)) + int(bool(found["kept"]))
		if bool(found["kept"]):
			aim["kept"] = int(aim["kept"]) + 1
			aim["broken"] = 0
			aim["last"] = KEPT
			feel(city, id, EconomyBalance.CHARTER_KEPT, EconomyBalance.CHARTER_KEPT_OTHERS, "the town kept its charter")
			lines.append("\"%s\" Kept: %s." % [words, found["now"]])
			if int(aim["kept"]) == EconomyBalance.CHARTER_KNOWN_YEARS:
				city.settlement.record("charter_known_%s_%d" % [id, city.construction.day], "%d years running the town had kept its word: \"%s\" People elsewhere had begun to say so." % [aim["kept"], words])
		else:
			aim["broken"] = int(aim["broken"]) + 1
			aim["kept"] = 0
			aim["last"] = BROKEN
			var harder: float = 2.0 if bool(aim["resworn"]) else 1.0
			feel(city, id, -EconomyBalance.CHARTER_BROKEN * harder, -EconomyBalance.CHARTER_BROKEN_OTHERS * harder, "the town broke its charter")
			lines.append("\"%s\" Broken: %s." % [words, found["now"]])
	city.charter["lines"] = lines
	city.charter["start"] = take_figures(city)

# What an aim long kept adds to the town's draw on newcomers (HouseholdMigration.get_attractiveness).
static func get_draw(city: City) -> int:
	var known: int = get_aims(city).filter(func(aim: Dictionary) -> bool: return int(aim["kept"]) >= EconomyBalance.CHARTER_KNOWN_YEARS).size()
	return known * EconomyBalance.CHARTER_DRAW

# --- Dead letters, and new lines ----------------------------------------------------------------------------

static func get_dead_letter(city: City) -> Dictionary:
	for aim: Dictionary in get_aims(city):
		if int(aim["broken"]) >= EconomyBalance.CHARTER_DEAD_YEARS and not bool(aim["resworn"]):
			return aim
	return {}

static func strike(city: City, id: String) -> void:
	var aim: Dictionary = get_aim(city, id)
	if aim.is_empty() or not is_sworn(city):
		return
	get_aims(city).erase(aim)
	(city.charter["struck"] as Array).append(id)
	feel(city, id, -EconomyBalance.CHARTER_STRUCK, 0.0, "a line struck from the charter")
	city.settlement.record("charter_struck_%d" % city.construction.day, "A line was struck from the charter: \"%s\"" % AIMS[id]["words"])

static func swear_again(city: City, id: String) -> void:
	var aim: Dictionary = get_aim(city, id)
	if aim.is_empty():
		return
	aim["resworn"] = true
	aim["broken"] = 0
	feel(city, id, EconomyBalance.CHARTER_SWORN, 0.0, "what the town swore to")
	city.settlement.record("charter_resworn_%d" % city.construction.day, "The town swore again to what it had not kept: \"%s\"" % AIMS[id]["words"])

# Whether a generation has passed since the charter was last opened, and there is something they would add.
static func is_generation_due(city: City) -> bool:
	return is_sworn(city) and city.construction.day - int(city.charter["asked"]) >= EconomyBalance.CHARTER_GENERATION_YEARS * Calendar.DAYS_PER_YEAR and get_aims(city).size() < EconomyBalance.CHARTER_MOST

static func add_line(city: City, id: String) -> void:
	if not is_generation_due(city):
		return
	city.charter["asked"] = city.construction.day
	if AIMS.has(id) and get_aim(city, id).is_empty():
		add_aim(city, id)
		feel(city, id, EconomyBalance.CHARTER_SWORN, 0.0, "what the town swore to")
		city.settlement.record("charter_added_%d" % city.construction.day, "The children of the founders added a line to the charter: \"%s\"" % AIMS[id]["words"])

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	var id: String = str(option.get("aim", ""))
	match str(option.get("do", "")):
		"choose": choose(city, id)
		"swear":
			# Not before there are enough to swear to, whoever asks.
			if get_aims(city).size() >= EconomyBalance.CHARTER_LEAST:
				swear(city)
		"strike": strike(city, id)
		"again": swear_again(city, id)
		"add": add_line(city, id)
		"leave": city.charter["asked"] = city.construction.day

# --- What the player reads ------------------------------------------------------------------------------------

static func describe_support(city: City, id: String) -> String:
	var fors: int = city.households.filter(func(household: Household) -> bool: return get_feeling(household, id) > 0.0).size()
	var against: int = city.households.filter(func(household: Household) -> bool: return get_feeling(household, id) < 0.0).size()
	return "%s hold to it%s" % [TownPetitions.plural(fors, "family", "families"), "" if against == 0 else ", %d would rather not" % against]

const ASK_TITLE: String = "What is this town for?"

# "2 of 3 chosen.", and what is still wanting before it can be sworn.
static func describe_chosen(city: City) -> String:
	var chosen: int = get_aims(city).size()
	return "%d chosen of %d at most%s." % [chosen, EconomyBalance.CHARTER_MOST_AT_FIRST, "; choose at least %d" % EconomyBalance.CHARTER_LEAST if chosen < EconomyBalance.CHARTER_LEAST else ""]

static func button(text: String, what: Dictionary) -> Dictionary:
	return {"text": text, "action": {"action": "charter"}.merged(what)}

# On the Overview: the charter to swear, a line long broken, a new generation.
static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city) or city.households.is_empty():
		return cards
	if not is_sworn(city):
		# The promises are read and sealed on their own sheet (CharterWindow).
		var lines: Array = ["The families want it said, before summer. Choose two or three promises.", "Each year's end they will ask whether you lived by them.", "If you say nothing by the end of the season, they will swear to what they hold dearest.", describe_chosen(city)]
		cards.append({"title": ASK_TITLE, "lines": lines, "buttons": [{"text": "Open the charter", "primary": true, "action": {"action": "open_charter"}}], "alert": true})
		return cards
	var dead: Dictionary = get_dead_letter(city)
	if not dead.is_empty():
		var id: String = str(dead["id"])
		cards.append({"title": "A line nobody keeps", "lines": [
			"\"%s\" The town has broken it %d years running. This year: %s." % [AIMS[id]["words"], int(dead["broken"]), read(city, id)["now"]],
			"Strike it out: it hurts those who held to it once, and is done with.",
			"Swear to it again: they take heart, and will hold it against you twice as much if it is broken."],
			"buttons": [button("Strike it out", {"do": "strike", "aim": id}), button("Swear to it again", {"do": "again", "aim": id})], "alert": true})
	elif is_generation_due(city):
		var lines: Array = ["Those who swore the charter are old or gone. Their children would add a line of their own."]
		var buttons: Array = []
		for id: String in get_offers(city, 3):
			buttons.append(button(str(AIMS[id]["words"]), {"do": "add", "aim": id}).merged({"detail": "%s %s." % [AIMS[id]["means"], describe_support(city, id)]}))
		buttons.append(button("Leave it as it is", {"do": "leave"}))
		cards.append({"title": "A new hand at the charter", "lines": lines, "buttons": buttons})
	return cards

# A promise that can't be weighed yet: what is left in the store at the end of winter means nothing in summer.
static func is_too_soon(city: City, id: String) -> bool:
	return id == "full_store" and city.get_season_index() != 3

# On the Community page: each line, how it stands this year and how long it has been kept.
# How the town stands by what it swore, in a line: "" with nothing sworn.
static func describe_standing(city: City) -> String:
	if not is_on(city) or not is_sworn(city) or get_aims(city).is_empty():
		return ""
	var states: Array = get_states(city)
	if not states.has(SLIPPING):
		return "The charter: %s.%s" % [count_states(city), " The one for winter wants 60 days' food left in spring." if states.has(WAITING) else ""]
	var id: String = str(get_aims(city)[states.find(SLIPPING)]["id"])
	return "The charter: %s. Slipping: \"%s\" (%s)" % [count_states(city), AIMS[id]["words"], read(city, id)["now"]]

# How each promise stands before the year's end, in the order they were sworn. "Kept" and "broken" are only for what has
# been judged; every page that counts promises counts them here.
const HOLDING: String = "holding"
const SLIPPING: String = "slipping"
const WAITING: String = "settled in spring"

static func get_state(city: City, id: String) -> String:
	return HOLDING if bool(read(city, id)["kept"]) else WAITING if is_too_soon(city, id) else SLIPPING

static func get_states(city: City) -> Array:
	return get_aims(city).map(func(aim: Dictionary) -> String: return get_state(city, str(aim["id"])))

# "all 3 promises holding so far", "2 of 3 promises holding so far, 1 settled in spring".
static func count_states(city: City) -> String:
	var states: Array = get_states(city)
	var holding: int = states.count(HOLDING)
	if holding == states.size():
		return "all %d promises holding so far" % holding if holding > 1 else "its promise is holding so far"
	return "%d of %d promises holding so far%s" % [holding, states.size(), ", %d settled in spring" % states.count(WAITING) if states.has(WAITING) else ""]

static func get_blocks(city: City) -> Array:
	if not is_on(city) or not is_sworn(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "The charter"}, {"kind": "buttons", "items": [{"text": "Read the charter", "action": {"action": "open_charter"}}]}]
	for aim: Dictionary in get_aims(city):
		var id: String = str(aim["id"])
		var now: Dictionary = read(city, id)
		var past: String = "Kept %s running." % TownPetitions.plural(int(aim["kept"]), "year", "years") if int(aim["kept"]) > 0 else ("Broken %s running." % TownPetitions.plural(int(aim["broken"]), "year", "years") if int(aim["broken"]) > 0 else "Not yet a year old.")
		blocks.append({"kind": "card", "title": str(AIMS[id]["words"]), "tag": get_state(city, id), "lines": ["%s So far this year: %s." % [AIMS[id]["means"], now["now"]], past], "muted": [describe_support(city, id) + "."]})
	return blocks
