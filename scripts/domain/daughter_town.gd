class_name DaughterTown
extends RefCounted

# A town founded from another (docs/REALM.md, R2). The player chooses who leads the settlers and where they go. Who
# follows is each family's own choice, and everything they take is gone from the town they leave.
#
# - A family goes for what it lacks here and who is going: no house or workshop of its own, hard months, a taste for
#   risk, a friend or kin in the leader. One that has built itself a good home stays.
# - Settlers are the same families there: name, values, skills, wounds, trust, and their ties and memories of one
#   another. Those who stayed are left behind, and a craft's way goes with whoever holds it.
# - A family of the old town leads. In a grown town most who follow come from its quarters (TownQuarters): some there are
#   always ready to go, and stand as households again once they do.
# - They take what they own. The community makes up the rest of what a founding needs, or they can't leave.
# - The new town starts with the old one's agreement on who owns what's made. Its leader keeps it (TownSteward) and
#   rules by its own view, so it need not stay like the town it came from.
# - The two are sisters (SisterTowns): the older starts by sharing the needs it can spare, until told otherwise.
#
# On with the whole world: City.product_lines[KEY]; the harness's meta is the same word. City.carried_names keeps
# settlers' names, which are otherwise worked out from the town they are in (FamilyNames).

const KEY: String = "daughter_towns"
const GONE: String = "settled_out"
# What of a family is its own wherever it lives. Work, home, plans and dealings with those left behind are not.
const CARRIED: Array[String] = [
	"population_capacity", "total_population", "working_adults", "lifecycle_stage", "young_children", "older_children", "adult_children",
	"family_trade", "spouse_from_outside", "generation", "succession_pressure", "age_in_stage", "child_age_months", "contentment",
	"fulfilled_ambitions", "proficiency", "proficiency_seeded", "larder", "larder_target_days", "wounds", "military_proficiency",
	"personality", "value_strengths", "value_evidence", "trust", "standing", "trust_progress", "standing_progress", "help_given",
	"help_received", "recognized", "civic_acts", "effort_stage", "noticed_merit",
]
const ENDINGS: Array[String] = ["stead", "ford", "field", "wick", "ham", "ton"]
const GOES: Dictionary = {"daring": 1.0, "hopeful": 0.5, "free_spirited": 0.5, "reformist": 0.5, "landholding": 0.5, "road": 0.5}
const STAYS: Dictionary = {"rooted": -1.5, "cautious": -1.0, "steady": -0.5, "traditionalist": -0.5, "old_ways": -0.5}

static func is_on(city: City) -> bool:
	return TownSteward.is_on(city) and (bool(city.product_lines.get(KEY, false)) or city.has_meta(KEY))

static func turn_on(city: City) -> void:
	city.product_lines[KEY] = true

# Those with a post here stay at it: the family that keeps this town, and a master who has given its word.
static func is_free(city: City, household: Household) -> bool:
	return household.working_adults > 0 and household != TownSteward.get_keeper(city) and not TownMasters.is_bound(city, household)

# --- Who would go ---------------------------------------------------------------------------------------------------

# Whether a family would leave behind `leader` (null: lead settlers itself): {"score" (over 0 goes), "terms"}.
static func weigh(city: City, household: Household, leader: Household = null) -> Dictionary:
	var terms: Array = []
	if household.house_building_id < 0:
		FamilyInitiative.add(terms, 1.5, "it has no house here")
	if FamilyInitiative.get_holding(city, household) == null:
		FamilyInitiative.add(terms, 0.5, "it has no workplace of its own")
	if household.hardship_points > 0:
		FamilyInitiative.add(terms, 0.5 * household.hardship_points, "life is hard here")
	if household.ladder_rung > 0:
		FamilyInitiative.add(terms, -1.0 * household.ladder_rung, "it has built a good home here")
	if household.contentment > 0:
		FamilyInitiative.add(terms, -0.25 * household.contentment, "it is content")
	var risk: int = HouseholdCharacter.get_axis(household, HouseholdCharacter.RISK)
	if risk != 0:
		FamilyInitiative.add(terms, 0.5 * risk, "it likes a venture" if risk > 0 else "it dislikes a risk")
	for leans: Dictionary in [GOES, STAYS]:
		for value: String in leans:
			var strength: int = HouseholdCharacter.get_strength(household, value)
			if strength > 0:
				FamilyInitiative.add(terms, float(leans[value]) * strength, "it holds with " + HouseholdCharacter.get_value_name(value).to_lower())
	if household.lifecycle_stage == Household.LIFECYCLE_OLD_COUPLE:
		FamilyInitiative.add(terms, -3.0, "its people are old")
	if leader == null:
		FamilyInitiative.add(terms, EconomyBalance.DAUGHTER_OFFICE, "it would lead a town")
	else:
		var tie: int = HouseholdMemory.get_disposition(household, leader.id)
		if tie != 0:
			FamilyInitiative.add(terms, 0.75 * tie, "it is fond of the family leading" if tie > 0 else "it can't abide the family leading")
		if city.get_lineage_origin_id(household) == city.get_lineage_origin_id(leader):
			FamilyInitiative.add(terms, 1.5, "its own kin lead")
	return {"score": FamilyInitiative.sum(terms), "terms": terms}

# The families of most standing who would lead settlers.
static func get_leaders(city: City) -> Array[Household]:
	var leaders: Array[Household] = []
	for entry: Dictionary in TownRegard.get_ranked(city, city.households.size()):
		var household: Household = entry["household"]
		if leaders.size() < EconomyBalance.STEWARD_CANDIDATES and is_free(city, household) and float(weigh(city, household)["score"]) > 0.0:
			leaders.append(household)
	return leaders

# The leader and those who would follow it, the most willing first; no more than a founding needs, and never so many
# that the town left behind is too small to live.
static func get_party(city: City, leader: Household) -> Array[Household]:
	var willing: Array = []
	for household: Household in city.households:
		if household != leader and is_free(city, household):
			var score: float = float(weigh(city, household, leader)["score"])
			if score > 0.0:
				willing.append({"household": household, "score": score})
	willing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"] or (a["score"] == b["score"] and a["household"].id < b["household"].id))
	var party: Array[Household] = [leader]
	for entry: Dictionary in willing.slice(0, maxi(0, mini(EconomyBalance.FOUNDING_FAMILIES, city.households.size() - EconomyBalance.DAUGHTER_KEEPS) - 1)):
		party.append(entry["household"])
	return party

# How many families of the quarters would follow whoever led settlers.
static func count_ready_in_quarters(city: City) -> int:
	return floori(TownQuarters.get_families(city) * EconomyBalance.DAUGHTER_QUARTERS_PART) if TownQuarters.is_open(city) else 0

# And how many of them there is room for beside those of the old town.
static func count_more(city: City, party: Array[Household]) -> int:
	return mini(count_ready_in_quarters(city), maxi(0, EconomyBalance.FOUNDING_FAMILIES - party.size()))

# So many families of the quarters made households, by lot, more from where more live.
static func call_from_quarters(city: City, count: int) -> Array[Household]:
	var called: Array[Household] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, city.construction.day, "settlers"])
	for _one in range(count):
		var pick: int = rng.randi_range(0, maxi(0, TownQuarters.get_families(city) - 1))
		for quarter: Dictionary in TownQuarters.get_list(city):
			for livelihood: String in (quarter["cohorts"] as Dictionary).keys():
				if pick < 0:
					break
				pick -= TownQuarters.count_families(quarter["cohorts"][livelihood])
				if pick < 0:
					var household: Household = TownQuarters.unfold(city, quarter, livelihood, rng)
					if household != null:
						called.append(household)
	return called

# --- What they take -------------------------------------------------------------------------------------------------

static func get_needs() -> Dictionary:
	return {"food": EconomyBalance.STARTING_FOOD, "wood": EconomyBalance.STARTING_WOOD, "tools": EconomyBalance.STARTING_TOOLS}

# What the community must add to what the settlers own.
static func get_supplies(party: Array[Household]) -> Dictionary:
	var supplies: Dictionary = get_needs()
	for good: String in supplies:
		var own: int = 0
		for household: Household in party:
			own += TownLedger.get_share(household, good)
		supplies[good] = maxi(0, int(supplies[good]) - own)
	return supplies

# And what is left of that to find once the settlers' chest is opened.
static func get_from_stores(city: City, party: Array[Household]) -> Dictionary:
	var supplies: Dictionary = get_supplies(party)
	for good: String in supplies:
		supplies[good] = maxi(0, int(supplies[good]) - SettlersChest.get_held(city, good))
	return supplies

# How many days' walk it is past the country the town knows, for a place so many regional tiles away.
static func get_days_out(tiles: float) -> int:
	return maxi(0, ceili((tiles - EconomyBalance.DAUGHTER_KNOWN_TILES) / EconomyBalance.DAUGHTER_TILES_A_DAY))

# What they eat on the way, out of the common store.
static func get_road_food(city: City, party: Array[Household], days: int) -> int:
	return ceili(count_going(city, party) * float(days) / EconomyBalance.PEOPLE_FED_PER_FOOD)

static func count_going(city: City, party: Array[Household]) -> float:
	return party.reduce(func(sum: int, household: Household) -> int: return sum + household.total_population, 0) + count_more(city, party) * EconomyBalance.TAKEN_FAMILY

# How far off, in regional tiles, the town's food would take those who follow this family.
static func get_reach(city: City, leader: Household) -> float:
	if leader == null:
		return 0.0
	var party: Array[Household] = get_party(city, leader)
	var spare: int = TownLedger.get_community(city, "food") - int(get_from_stores(city, party)["food"])
	return EconomyBalance.DAUGHTER_KNOWN_TILES + floorf(maxf(0.0, spare) * EconomyBalance.PEOPLE_FED_PER_FOOD / count_going(city, party)) * EconomyBalance.DAUGHTER_TILES_A_DAY

# Why settlers can't leave behind this family now, "" when they can.
static func get_why_not(city: City, leader: Household) -> String:
	if not is_on(city):
		return "The town can't send settlers."
	if TownQuarters.get_town_families(city) < EconomyBalance.DAUGHTER_KEEPS + EconomyBalance.DAUGHTER_LEAST:
		return "The town is too small to send settlers. It needs %d families." % (EconomyBalance.DAUGHTER_KEEPS + EconomyBalance.DAUGHTER_LEAST)
	if leader == null or not city.households.has(leader) or not is_free(city, leader):
		return "No family would lead them."
	var party: Array[Household] = get_party(city, leader)
	var going: int = party.size() + count_more(city, party)
	if going < EconomyBalance.DAUGHTER_LEAST:
		return "Only %d would go with it. A founding needs %d families." % [going - 1, EconomyBalance.DAUGHTER_LEAST]
	var supplies: Dictionary = get_from_stores(city, party)
	for good: String in supplies:
		if TownLedger.get_community(city, good) < int(supplies[good]):
			return "The community must give them %d %s, and has %d." % [supplies[good], good, TownLedger.get_community(city, good)]
	return ""

# --- Going ----------------------------------------------------------------------------------------------------------

# A town with no one in it yet, for the settlers to come to. The caller gives it its land and its nation, then calls
# settle (main.gd, and the harness).
static func make_town(parent: City, town_name: String, tile: Vector2, seed_value: int) -> City:
	var town: City = City.new(town_name, tile, City.ROLE_PLAYER, 0, seed_value)
	for good: String in get_needs():
		town.resources[good] = 0
	# The month of the world, not of the town: what a crown does, and when, is read from it.
	town.resources["migration_month_index"] = int(parent.resources.get("migration_month_index", 0))
	town.day_of_year = parent.day_of_year
	town.influence.enabled = parent.influence.enabled
	town.influence.town_view = parent.influence.town_view
	town.set_hand_method_fallback(parent.influence.enabled)
	town.social.set_enabled(parent.social.enabled)
	town.compact = parent.compact.duplicate()
	town.release = parent.release
	TownWeather.carry_on(parent, town)
	if WholeWorld.is_on(parent):
		WholeWorld.turn_on(town)
	else:
		if ProductLines.is_on(parent):
			ProductLines.turn_on(town)
		TownSteward.turn_on(town)
		turn_on(town)
	return town

# The settlers leave one town and are in the other, `days` beyond the country it knows. False, and nothing changed, when
# they can't go.
static func settle(parent: City, leader: Household, town: City, days: int = 0) -> bool:
	if get_why_not(parent, leader) != "" or not town.households.is_empty():
		return false
	var party: Array[Household] = get_party(parent, leader)
	var on_the_road: int = get_road_food(parent, party, days)
	if on_the_road > TownLedger.get_community(parent, "food") - int(get_from_stores(parent, party)["food"]):
		return false
	if on_the_road > 0:
		parent.remove_resource("food", on_the_road, "settlers")
	party.append_array(call_from_quarters(parent, count_more(parent, party)))
	var supplies: Dictionary = get_supplies(party)
	var ids: Dictionary = {}
	for index: int in party.size():
		ids[party[index].id] = index
	var kin: Dictionary = {}
	for household: Household in party:
		var line: int = parent.get_lineage_origin_id(household)
		if not kin.has(line):
			kin[line] = ids[household.id]
			name_in(town, "lineage", ids[household.id], FamilyNames.get_lineage(parent, household))
		name_in(town, "head", ids[household.id], FamilyNames.get_head(parent, household))
	for household: Household in party:
		town.households.append(make_settler(parent, household, ids, kin))
	for index: int in party.size():
		carry_goods(parent, party[index], town, town.households[index])
		carry_ways(parent, party[index], town, town.households[index], ids)
	for good: String in supplies:
		var from_chest: int = mini(int(supplies[good]), SettlersChest.get_held(parent, good))
		if int(supplies[good]) > from_chest:
			parent.remove_resource(good, int(supplies[good]) - from_chest, "settlers")
		if from_chest > 0:
			parent.settlers_chest[good] = SettlersChest.get_held(parent, good) - from_chest
		if int(supplies[good]) > 0:
			town.add_resource(good, int(supplies[good]), "brought")
	for household: Household in party:
		leave(parent, household)
	parent.resources[GONE] = int(parent.resources.get(GONE, 0)) + party.size()
	parent.update_shelter_counts()
	parent.update_worker_counts()
	parent.auto_assign_workers()
	parent.settlement.record("daughter_%s" % town.name, "%d families left to found %s" % [party.size(), town.name])

	town.resources["temporary_shelter_capacity"] = maxi(int(town.resources["temporary_shelter_capacity"]), town.get_total_population())
	town.recalculate_household_succession_pressures()
	town.update_shelter_counts()
	HomeSites.ensure_starting_land(town)
	town.settlement.record("founded_from", "%d families of %s founded the town" % [party.size(), parent.name])
	TownSteward.appoint(town, town.households[0])
	Realm.join(town, parent)
	GoodName.begin_from(town, parent)
	if parent.global_site.x >= 0 and town.global_site.x >= 0:
		SisterTowns.change_deal(parent, SisterTowns.get_key(town), {"how": SisterTowns.SHARE, "what": SisterTowns.NEEDS})
	return true

static func name_in(town: City, salt: String, id: int, text: String) -> void:
	if not town.carried_names.has(salt):
		town.carried_names[salt] = {}
	town.carried_names[salt][id] = text

static func make_settler(parent: City, from: Household, ids: Dictionary, kin: Dictionary) -> Household:
	var settler: Household = Household.new(ids[from.id], -1, from.preference, from.total_population, Household.RESIDENCE_TEMPORARY)
	settler.set_values(from.values.duplicate(true))
	for field: String in CARRIED:
		var value: Variant = from.get(field)
		settler.set(field, value.duplicate(true) if value is Array or value is Dictionary else value)
	settler.origin_household_id = kin[parent.get_lineage_origin_id(from)]
	settler.came_from = parent.name
	settler.parent_household_id = ids.get(from.parent_household_id, -1)
	settler.second_parent_household_id = ids.get(from.second_parent_household_id, -1)
	# It takes up again the work it knows, as a family prepared for a trade does.
	var holding: Building = FamilyInitiative.get_holding(parent, from)
	var trade: String = BuildingTiers.get_base_type(holding.type) if holding != null else ""
	settler.prepared_trade = trade if FoundingPreparation.TRADES.has(trade) else ""
	# The new town counts its days from now, so what was is so many days before its first.
	var today: int = parent.construction.day
	for value: String in from.value_changed_day:
		settler.value_changed_day[value] = int(from.value_changed_day[value]) - today
	for tie: Dictionary in from.ties:
		if ids.has(int(tie["with"])):
			var kept: Dictionary = tie.duplicate(true)
			kept["with"] = ids[int(tie["with"])]
			kept["since"] = int(tie.get("since", today)) - today
			settler.ties.append(kept)
	for memory: Dictionary in from.memories:
		var recalled: Dictionary = memory.duplicate(true)
		recalled["day"] = int(memory["day"]) - today
		recalled["with"] = ids.get(int(memory.get("with", -1)), -1)
		settler.memories.append(recalled)
	settler.update_labor_capacity()
	return settler

# All a family owns goes with it. Money no one there knows is changed for its metal.
static func carry_goods(parent: City, from: Household, town: City, settler: Household) -> void:
	for good: String in from.stores_share.keys():
		var amount: int = TownLedger.get_share(from, good)
		TownLedger.set_share(from, good, 0)
		if amount <= 0:
			continue
		parent.remove_resource(good, amount, "settlers")
		var now: String = good
		if ForeignCoin.is_foreign(good) and ForeignCoin.get_nation(town, good).is_empty():
			now = NationCoin.COIN
			amount = int(float(amount) * ForeignCoin.get_metal_worth(ForeignCoin.get_nation(parent, good)) / NationCoin.get_metal_worth(town)) if NationCoin.is_on(town) and not ForeignCoin.get_nation(parent, good).is_empty() else 0
		if amount > 0:
			town.add_resource(now, amount, "brought")
			TownLedger.set_share(settler, now, TownLedger.get_share(settler, now) + amount)

static func carry_ways(parent: City, from: Household, town: City, settler: Household, ids: Dictionary) -> void:
	for craft: String in CraftWays.get_held(parent, from):
		var way: Dictionary = CraftWays.get_way(parent, craft)
		var held: Dictionary = way["holders"][str(from.id)]
		var ways: Dictionary = ProductLines.get_table(town, CraftWays.KEY)
		if not ways.has(craft):
			ways[craft] = {"holders": {}, "name": way["name"], "since": int(way["since"]) - parent.construction.day, "old": way["old"]}
		ways[craft]["holders"][str(settler.id)] = {"from": ids.get(int(held["from"]), -1), "day": int(held["day"]) - parent.construction.day}
		(way["holders"] as Dictionary).erase(str(from.id))
		if (way["holders"] as Dictionary).is_empty():
			CraftWays.lose(parent, craft)

static func leave(parent: City, household: Household) -> void:
	HouseholdMigration.release_departing_household_work(parent, household, 0)
	parent.households.erase(household)

# --- For the player --------------------------------------------------------------------------------------------------

static func get_blocks(city: City) -> Array:
	var families: int = TownQuarters.get_town_families(city)
	if not is_on(city) or families < EconomyBalance.DAUGHTER_KEEPS and SettlersChest.is_empty(city):
		return []
	var heading: Dictionary = {"kind": "heading", "text": "Founding another town"}
	if families < EconomyBalance.DAUGHTER_KEEPS + EconomyBalance.DAUGHTER_LEAST:
		return [heading, {"kind": "text", "text": "With %d families, some could leave to found a town of their own. Until then their stores can be put by." % (EconomyBalance.DAUGHTER_KEEPS + EconomyBalance.DAUGHTER_LEAST), "muted": true}, SettlersChest.get_card(city)]
	var blocks: Array = [heading,
		{"kind": "text", "text": "Families would follow one they trust to land of their own. They take all they own, and the community gives the rest of what a founding needs. The family that leads them keeps the new town.", "muted": true}]
	if int(city.realm.get("in_person", 0)) >= int(city.realm.get("can_hold", EconomyBalance.REALM_IN_PERSON)):
		blocks.append({"kind": "text", "text": Realm.describe_reach(city)})
	blocks.append(SettlersChest.get_card(city))
	var leaders: Array[Household] = get_leaders(city)
	if leaders.is_empty():
		blocks.append({"kind": "text", "text": "No family wants to leave. Those without a house or a workplace go most readily, and those who like a venture."})
	for leader: Household in leaders:
		blocks.append(get_card(city, leader))
	return blocks

static func get_card(city: City, leader: Household) -> Dictionary:
	var card: Dictionary = {"kind": "card", "title": "Behind %s" % FamilyNames.get_full(city, leader), "lines": [TownSteward.describe_view(leader)] + describe_party(city, leader).slice(1), "columns": 1}
	var why_not: String = get_why_not(city, leader)
	if why_not != "":
		card["muted"] = [why_not]
	else:
		card["buttons"] = [{"text": "Choose where", "action": {"action": "send_settlers", "id": leader.id}}]
	return card

# On the Overview: once, that a town of their own is what some would like; later, that they could go.
static func get_notices(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city) or TownSteward.is_kept(city) or TownQuarters.get_town_families(city) < EconomyBalance.DAUGHTER_KEEPS + EconomyBalance.DAUGHTER_LEAST:
		return cards
	if not city.settlers_chest.is_empty() and not SettlersChest.is_full(city):
		return cards
	var leaders: Array[Household] = get_leaders(city)
	if leaders.is_empty():
		return cards
	var names: String = FamilyNames.get_full(city, leaders[0])
	if SettlersChest.is_full(city):
		if get_why_not(city, leaders[0]) == "":
			cards.append({"title": "The settlers' chest is full", "lines": ["%s and others would leave to found a town. All they need is put by." % names], "buttons": [{"text": "See who would lead them", "action": {"action": "show_tab", "tab": "community"}}]})
		return cards
	var put_by: Callable = func(text: String, pace: String, detail: String) -> Dictionary: return {"text": text, "detail": detail, "action": {"action": "settlers_chest", "do": "pace", "pace": pace}}
	cards.append({"title": "Some want a town of their own", "lines": ["%s would lead settlers to new land. A founding needs %s." % [names, ", ".join(get_needs().keys().map(func(good: String) -> String: return "%d %s" % [int(get_needs()[good]), good]))]],
		"buttons": [put_by.call("Put a little by each month", SettlersChest.SOME, "A quarter of what the community can spare."), put_by.call("Put by all we can", SettlersChest.ALL, "Sooner, and with less left for a bad year here."), put_by.call("Not yet", SettlersChest.NONE, "You can change this on the Community page.")]})
	return cards

# How the leader would rule, who goes, and what the town loses by it.
static func describe_party(city: City, leader: Household) -> Array[String]:
	if leader == null:
		return ["No one is left to lead them."]
	var party: Array[Household] = get_party(city, leader)
	var people: int = 0
	var trades: Dictionary = {}
	var ways: Array[String] = []
	for household: Household in party:
		people += household.total_population
		var holding: Building = FamilyInitiative.get_holding(city, household)
		var trade: String = BuildingTiers.get_display_name(holding.type).to_lower() if holding != null else "no workplace"
		trades[trade] = int(trades.get(trade, 0)) + 1
		for craft: String in CraftWays.get_held(city, household):
			if CraftWays.get_holders(city, craft).all(func(holder: Household) -> bool: return party.has(holder)) and not ways.has(CraftWays.name_craft(craft)):
				ways.append(CraftWays.name_craft(craft))
	var work: Array = trades.keys().map(func(trade: String) -> String: return "%s %d" % [trade, trades[trade]])
	var lines: Array[String] = ["%s: %s" % [FamilyNames.get_full(city, leader), TownSteward.describe_view(leader)], "%d families would go, %d people: %s." % [party.size(), people, ", ".join(work)]]
	var more: int = count_more(city, party)
	if more > 0:
		lines.append("%d more %s from the quarters would join them." % [more, "family" if more == 1 else "families"])
	if not ways.is_empty():
		lines.append("With them goes all this town knows of the master's way: %s." % ", ".join(ways))
	var supplies: Dictionary = get_from_stores(city, party)
	var given: Array = supplies.keys().filter(func(good: String) -> bool: return int(supplies[good]) > 0).map(func(good: String) -> String: return "%d %s" % [supplies[good], good])
	if not given.is_empty():
		lines.append("The community gives %s." % ", ".join(given))
	return lines

# The new town is called for the family that leads it: Harrowstead.
static func get_name_for(city: City, leader: Household, towns: Array[City]) -> String:
	var line: String = FamilyNames.get_lineage(city, leader)
	var first: int = absi(hash([city.founding_seed, leader.id, city.construction.day]))
	for step: int in ENDINGS.size():
		var name: String = line + ENDINGS[(first + step) % ENDINGS.size()]
		if not towns.any(func(town: City) -> bool: return town.name == name):
			return name
	return "New " + line
