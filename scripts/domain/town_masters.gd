class_name TownMasters
extends RefCounted

# Bringing in a master (docs/MASTERS_AND_WAYS.md; docs/TOWN_TRADES_PROPOSAL.md, T2). The community sends for a family
# that knows a way of a craft no one here has (CraftWays), and gives its word on three things: a home, its keep, and
# who may learn from it.
#
# - Who may learn is the choice that lasts. "own": the way stays in the master's family; it comes gladly, and the
#   town's craft hangs on one house. "pupil": it teaches one family the player chooses; others were not chosen.
#   "open": it teaches whoever works the craft, and a few more families who want to learn; slower, fewer masters will come, and nobody owns it after.
# - It lodges where it can and builds its home from the community's timber, as any family without one does. With none
#   by the half year, the town has broken its word.
# - No master sets out for a town that can't show half a year's keep, and that much is handed over when it comes. So a
#   town learns it can't afford one before it gives its word, not after.
# - Its keep is food from the community, every month for three years. In a hungry winter the town feeds a stranger
#   while its own go short, and they notice; or it breaks its word. Where the community has too little, a family
#   learning from it pays for its learning. Unpaid, a master who can live by its craft stays, resents it and teaches no
#   one; one who can't goes. So open teaching asks for a community that pays, and secrets ask for nothing.
# - A town that breaks its word waits long for the next master: they talk.
# - It brings its own people's values, and a pupil takes some of them on with the craft.
# - A small town that could not support the trade yet can start it with a master (ProductLines.refresh_offered).
# - When its years are up it stays or goes by how it was treated: paid, at work, among friends, wed into the town.
#   Gone before anyone learned, the way goes with it.
# - Other towns send for any family that holds a way, long after the master's years: match them, let it choose, or
#   forbid it, which keeps the family and not its goodwill.
#
# Kept in City.product_lines["masters"], so a town without the lines keeps nothing: "on", "draft", "offer" ({"craft",
# "teach", "keep", "since"}), "broken" (the day the town last broke its word), "master" ({"id", "craft", "teach", "keep", "came", "until",
# "pupil", "class" (ids of the families not at the craft who come to learn, taught openly), "taught" ({id: months}), "unpaid", "paid_by" (who paid last: a family's id, or -1), "laid_by" (months already handed over), "gift"}), "bid" ({"id", "craft", "town", "until"}), "last_bid", "held"
# ({id: day}: families forbidden to go), "news".

const META: String = "town_masters"
const KEY: String = "masters"
const CRAFTS: Array[String] = ["toolmaker", "joiner", "tannery", "weaver", "potter", "stoneworks", "limeworks", "miller", "bronze_foundry"]
const OWN: String = "own"
const PUPIL: String = "pupil"
const OPEN: String = "open"
const TEACHING: Array[String] = [PUPIL, OPEN, OWN]
const TEACHING_NAMES: Dictionary = {PUPIL: "One family learns", OPEN: "Anyone may learn", OWN: "It keeps its secrets"}
const TEACHING_NOTES: Dictionary = {
	PUPIL: "It teaches one family, and you choose which. Families passed over will remember it.",
	OPEN: "It teaches every family at the craft, and up to %d more who want to learn. Slower to learn, and fewer masters will come on such terms, but no one house owns it after." % EconomyBalance.MASTER_CLASS,
	OWN: "Masters come gladly on these terms. The way stays in that family, and the town's craft hangs on it.",
}
const PLAIN: String = "plain"
const GENEROUS: String = "generous"
const STOPPED: String = "stopped"

static func is_on(city: City) -> bool:
	return ProductLines.is_on(city) and TownCompact.is_set(city) and (bool(get_state(city).get("on", false)) or city.has_meta(META))

static func turn_on(city: City) -> void:
	ProductLines.get_table(city, KEY)["on"] = true

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(KEY, {})

static func get_part(city: City, part: String) -> Dictionary:
	return get_state(city).get(part, {})

static func get_master(city: City) -> Household:
	var record: Dictionary = get_part(city, "master")
	return null if record.is_empty() else city.get_household_by_id(int(record["id"]))

static func is_bound(city: City, household: Household) -> bool:
	var record: Dictionary = get_part(city, "master")
	return not record.is_empty() and int(record["id"]) == household.id

# A small town may take up a trade it is too small for, with someone who knows it (ProductLines.refresh_offered).
static func opens(city: City, trade: String) -> bool:
	return str(get_part(city, "master").get("craft", "")) == trade

# --- The offer ---------------------------------------------------------------------------------------------

# The crafts a master could work on this land, and whose way no one here holds.
static func get_crafts(city: City) -> Array[String]:
	var crafts: Array[String] = []
	for craft: String in CRAFTS:
		if CraftWays.get_way(city, craft).is_empty() and could_work(city, craft):
			crafts.append(craft)
	return crafts

static func could_work(city: City, craft: String) -> bool:
	var land: Dictionary = city.product_lines.get(ProductLines.LAND, {})
	if not ProductLines.is_line_trade(craft):
		var deposit: String = TownDeposits.get_deposit_kind(craft)
		return Industries.is_offered(city, craft) and (deposit == "" or bool(land.get(deposit, false)))
	return ProductLines.land_allows(city, craft) and ProductLines.get_recipes(craft).any(func(recipe: Dictionary) -> bool: return int(recipe["level"]) == ProductLines.HAND_WORK and ProductLines.has_land(city, recipe) and (not recipe.has("digs") or bool(land.get(str(recipe["digs"]), false))))

static func get_draft(city: City) -> Dictionary:
	var crafts: Array[String] = get_crafts(city)
	var draft: Dictionary = {"craft": "", "teach": PUPIL, "keep": PLAIN}
	draft.merge(get_part(city, "draft"), true)
	if not crafts.has(str(draft["craft"])):
		draft["craft"] = crafts[0] if not crafts.is_empty() else ""
	return draft

static func change_draft(city: City, part: String, steps: int) -> void:
	var choices: Array = {"craft": get_crafts(city), "teach": TEACHING, "keep": [PLAIN, GENEROUS]}.get(part, [])
	if choices.is_empty():
		return
	var draft: Dictionary = get_draft(city)
	draft[part] = choices[posmod(choices.find(draft[part]) + steps, choices.size())]
	ProductLines.get_table(city, KEY)["draft"] = draft

# Why no master can be sent for on these terms ("" when one can).
static func get_blocker(city: City, draft: Dictionary) -> String:
	var craft: String = str(draft["craft"])
	if craft == "":
		return "There is no craft here a master could teach the town."
	var right: Dictionary = GreatFamilies.get_table(city, "rights").get(craft, {})
	if not right.is_empty():
		return "%s hold the right to the %s's trade. No master will come to be shut out of it." % [TownHalls.capitalize(GreatFamilies.name_line(city, int(right["line"]))), CraftWays.name_craft(craft)]
	var first: int = get_first_keep(city, str(draft["keep"]))
	if TownLedger.get_community(city, "food") < first:
		return "No master sets out until the town can show its first %d months' keep: %d food. The community holds %d." % [EconomyBalance.MASTER_LAID_BY_MONTHS, first, TownLedger.get_community(city, "food")]
	return ""

static func send(city: City) -> bool:
	var draft: Dictionary = get_draft(city)
	if not is_on(city) or not get_part(city, "offer").is_empty() or not get_part(city, "master").is_empty() or get_blocker(city, draft) != "":
		return false
	var state: Dictionary = ProductLines.get_table(city, KEY)
	state["offer"] = {"craft": draft["craft"], "teach": draft["teach"], "keep": draft["keep"], "since": city.construction.day}
	state["news"] = ""
	return true

# A month's food for a family of so many, by the keep it was promised.
static func get_keep_cost(city: City, people: int, keep: String) -> int:
	return city.get_food_consumption_for_population(people) * Calendar.DAYS_PER_MONTH * int(EconomyBalance.MASTER_KEEP.get(keep, 0))

# What is handed over when it comes.
static func get_first_keep(city: City, keep: String) -> int:
	return get_keep_cost(city, EconomyBalance.MASTER_PEOPLE, keep) * EconomyBalance.MASTER_LAID_BY_MONTHS

# The chance a month, in percent, that a master takes the offer, and why.
static func get_chance(city: City, offer: Dictionary) -> Dictionary:
	var terms: Array = []
	FamilyInitiative.add(terms, EconomyBalance.MASTER_CHANCE, "masters look for a place")
	FamilyInitiative.add(terms, float(EconomyBalance.MASTER_CHANCE_TEACH[str(offer["teach"])]), {OWN: "it may keep its secrets", OPEN: "it must teach all comers", PUPIL: "it would teach one family"}[str(offer["teach"])])
	if str(offer["keep"]) == GENEROUS:
		FamilyInitiative.add(terms, EconomyBalance.MASTER_CHANCE_GENEROUS, "the keep is generous")
	if TownOrders.is_on(city) and TownOrders.makes(str(offer["craft"]), str(TownOrders.get_order(city).get("good", ""))):
		FamilyInitiative.add(terms, EconomyBalance.MASTER_CHANCE_ORDER, "the town has promised to buy such work")
	FamilyInitiative.add(terms, EconomyBalance.MASTER_CHANCE_TOWN * float(HouseholdMigration.get_attractiveness(city) - HouseholdMigration.BASE_ATTRACTION), "how the town is spoken of")
	if remembers_broken_word(city):
		FamilyInitiative.add(terms, -EconomyBalance.MASTER_CHANCE_BROKEN, "the town broke its word to the last one")
	if HouseholdMigration.count_short_families(city) > 0:
		return {"percent": 0, "terms": terms, "hungry": true}
	if TownLedger.get_community(city, "food") < get_first_keep(city, str(offer["keep"])):
		return {"percent": 0, "terms": terms, "hungry": false, "bare": true}
	return {"percent": clampi(roundi(FamilyInitiative.sum(terms)), 0, EconomyBalance.MASTER_CHANCE_MOST), "terms": terms, "hungry": false}

static func remembers_broken_word(city: City) -> bool:
	return get_state(city).has("broken") and city.construction.day - int(get_state(city)["broken"]) < EconomyBalance.MASTER_BROKEN_DAYS

static func wait_for_master(city: City) -> void:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var offer: Dictionary = state["offer"]
	if city.construction.day - int(offer["since"]) >= EconomyBalance.MASTER_OFFER_DAYS:
		state.erase("offer")
		state["news"] = "No master of the %s's trade took the town's offer in a year of asking." % CraftWays.name_craft(offer["craft"])
	elif make_rng(city, "answer").randi_range(0, 99) < int(get_chance(city, offer)["percent"]):
		arrive(city)

# The timber the community must have for the master's home, where no house stands empty.
static func get_home_timber(city: City) -> int:
	return int(EconomyBalance.get_build_cost(Building.BUILDING_HOUSE).get("wood", 0)) if city.get_empty_house_building_ids().is_empty() else 0

static func arrive(city: City) -> Household:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var offer: Dictionary = state["offer"]
	var craft: String = str(offer["craft"])
	var rng: RandomNumberGenerator = make_rng(city, "arrive")
	# With no house empty it lodges, and builds its own (FamilyDevelopment).
	var houses: Array[int] = city.get_empty_house_building_ids()
	var house_id: int = -1 if houses.is_empty() else houses[0]
	var household: Household = Household.new(city.get_next_household_id(), house_id, Household.WORK_PREF_NEUTRAL, EconomyBalance.MASTER_PEOPLE, Household.RESIDENCE_TEMPORARY if house_id < 0 else Household.RESIDENCE_HOUSED)
	household.working_adults = 2
	household.young_children = 1
	household.lifecycle_stage = Household.LIFECYCLE_YOUNG_FAMILY
	household.origin_household_id = household.id
	household.generation = 0
	household.came_from = TownOrigins.AWAY
	# Its own people's values, not the town's; nobody is a master at work it hates.
	for attempt: int in EconomyBalance.MASTER_VALUE_TRIES:
		household.set_values(CultureValues.inherit_profile([], rng, HouseholdMigration.get_regional_value_counts(city)))
		if household.get_match_quality(craft) != CultureEffects.MATCH_POOR:
			break
	household.family_trade = HouseholdMigration.get_family_trade_for_calling(household.values)
	if house_id >= 0:
		household.move_to_house(house_id)
	household.update_labor_capacity()
	city.households.append(household)
	NationCoin.give_purse(city, household)
	HouseholdEconomy.ensure_seeded(city, household)
	household.proficiency[craft] = 1.0
	city.resources["arrived_households"] = int(city.resources["arrived_households"]) + 1
	city.log_household_lifecycle_event(0, household.id, "MasterArrived", "craft=" + craft)
	state["master"] = {"id": household.id, "craft": craft, "teach": offer["teach"], "keep": offer["keep"], "came": city.construction.day, "until": city.construction.day + EconomyBalance.MASTER_DAYS, "pupil": -1, "class": [], "taught": {}, "unpaid": 0, "paid_by": -1, "laid_by": EconomyBalance.MASTER_LAID_BY_MONTHS, "gift": false}
	TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + mini(get_first_keep(city, str(offer["keep"])), TownLedger.get_community(city, "food")))
	state.erase("offer")
	state["news"] = ""
	CraftWays.give(city, household, craft, -1)
	city.settlement.record("master_%d" % household.id, "%s came to the town at its asking, a master of the %s's trade" % [FamilyNames.get_full(city, household), CraftWays.name_craft(craft)])
	# Those already at the craft had no such help.
	if str(offer["teach"]) != OPEN:
		for other: Household in city.households:
			if other != household and works_at(city, other, craft):
				HouseholdMemory.touch_tie(city, other, household, -1, "The town brought a stranger in above us")
				city.social.adjust_trust(other, -EconomyBalance.MASTER_PASSED_OVER, "a master brought in above it")
	city.update_shelter_counts()
	city.update_worker_counts()
	ProductLines.refresh_offered(city)
	return household

# Taken back before anyone answered, it costs nothing.
static func withdraw(city: City) -> void:
	if get_part(city, "offer").is_empty():
		return
	var state: Dictionary = ProductLines.get_table(city, KEY)
	state.erase("offer")
	state["news"] = "The town took back its offer."

# The master leaves unpaid or without the home it was promised; its neighbours and other masters take note.
static func break_word(city: City, master: Household, how: String) -> void:
	leave(city, master, how)
	ProductLines.get_table(city, KEY)["broken"] = city.construction.day
	for household: Household in city.households:
		city.social.adjust_trust(household, -EconomyBalance.MASTER_BROKEN_WORD, "the town broke its word to a master")

static func is_homeless(household: Household) -> bool:
	return household.housing_status != Household.RESIDENCE_HOUSED

# --- The master's years --------------------------------------------------------------------------------------

static func works_at(city: City, household: Household, craft: String) -> bool:
	var holding: Building = FamilyInitiative.get_holding(city, household)
	return holding != null and BuildingTiers.get_base_type(holding.type) == craft

static func has_home_craft(household: Household, craft: String) -> bool:
	return SecondCraft.is_craft(household.secondary_activity) and SecondCraft.get_trade(household.secondary_activity) == craft

static func is_at_craft(city: City, household: Household, craft: String) -> bool:
	return works_at(city, household, craft) or has_home_craft(household, craft)

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	if not get_part(city, "offer").is_empty():
		wait_for_master(city)
	if not get_part(city, "master").is_empty():
		live_a_month(city)
	CraftWays.advance_month(city)
	watch_bids(city)

static func live_a_month(city: City) -> void:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var record: Dictionary = state["master"]
	var master: Household = get_master(city)
	if master == null:
		state.erase("master")
		state["news"] = "The master the town brought in is gone."
		return
	pay_keep(city, master, record)
	if int(record["unpaid"]) >= EconomyBalance.MASTER_UNPAID_LEAVES and not can_feed_itself(city, master):
		break_word(city, master, "left, its keep unpaid")
		return
	if is_homeless(master) and city.construction.day - int(record["came"]) >= EconomyBalance.MASTER_HOME_DAYS:
		break_word(city, master, "left, never given the home it was promised")
		return
	teach(city, master, record)
	if city.construction.day >= int(record["until"]):
		if float(get_mood(city, master)["score"]) >= 0.0:
			state.erase("master")
			master.contentment = mini(EconomyBalance.MAX_CONTENTMENT, master.contentment + 1)
			state["news"] = "%s's years are up, and the family has chosen to stay." % FamilyNames.get_full(city, master)
			city.settlement.record("master_stays_%d" % master.id, "%s, free to go, made the town its home" % FamilyNames.get_full(city, master))
		else:
			leave(city, master, "left when its years were up")

static func can_feed_itself(city: City, master: Household) -> bool:
	return TownLedger.get_share(master, "food") >= get_keep_cost(city, master.total_population, PLAIN)

static func pay_keep(city: City, master: Household, record: Dictionary) -> void:
	var owed: int = get_keep_cost(city, master.total_population, str(record["keep"]))
	var held: int = TownLedger.get_community(city, "food")
	record["paid_by"] = -1
	# The first months were handed over when it came.
	if int(record["laid_by"]) > 0:
		record["laid_by"] = int(record["laid_by"]) - 1
		resent_its_bread(city, master)
		return
	if owed > 0 and held < owed:
		# A family pays for its learning, if it can and still eat.
		for pupil: Household in get_pupils(city):
			if TownLedger.get_share(pupil, "food") >= owed + get_keep_cost(city, pupil.total_population, PLAIN) * EconomyBalance.MASTER_PUPIL_KEEPS_MONTHS:
				TownLedger.set_share(pupil, "food", TownLedger.get_share(pupil, "food") - owed)
				TownLedger.set_share(master, "food", TownLedger.get_share(master, "food") + owed)
				record["unpaid"] = 0
				record["paid_by"] = pupil.id
				return
	if owed <= 0 or held < owed:
		record["unpaid"] = int(record["unpaid"]) + 1
		if int(record["unpaid"]) <= EconomyBalance.MASTER_UNPAID_LEAVES:
			city.social.adjust_trust(master, -EconomyBalance.MASTER_UNPAID_TRUST, "its keep went unpaid")
		return
	record["unpaid"] = 0
	TownLedger.set_share(master, "food", TownLedger.get_share(master, "food") + owed)
	resent_its_bread(city, master)

# Bread for the stranger while others go without. Those who hold with rank mind it less.
static func resent_its_bread(city: City, master: Household) -> void:
	for household: Household in city.households:
		if household == master or household.short_days_this_month <= 0 or HouseholdCharacter.get_strength(household, "hierarchical") > 0:
			continue
		city.social.adjust_trust(household, -EconomyBalance.MASTER_FED_FIRST * (1.0 + float(HouseholdCharacter.get_strength(household, "egalitarian"))), "the master ate while it went hungry")
		if HouseholdMemory.get_disposition(household, master.id) > -2:
			HouseholdMemory.touch_tie(city, household, master, -1, "They ate from the town's store while we went hungry")

# Families who could learn from the master, the likeliest first: {"household", "score", "terms"}.
static func get_candidates(city: City) -> Array:
	return rank_learners(city).slice(0, EconomyBalance.MASTER_CANDIDATES)

static func rank_learners(city: City) -> Array:
	var record: Dictionary = get_part(city, "master")
	var master: Household = get_master(city)
	if master == null:
		return []
	var craft: String = str(record["craft"])
	var found: Array = []
	for household: Household in TownPetitions.get_ordered(city):
		if household == master or household.labor_capacity <= 0 or CraftWays.holds(city, household, craft):
			continue
		var terms: Array = []
		var level: float = HouseholdEconomy.get_level(household, craft)
		if level >= HouseholdEconomy.FORGOTTEN_BELOW:
			FamilyInitiative.add(terms, 2.0 * level, "knows the trade a little" if level < 0.35 else "knows the trade")
		var match_quality: String = household.get_match_quality(craft)
		if match_quality == CultureEffects.MATCH_GOOD:
			FamilyInitiative.add(terms, 1.0, "is drawn to the work")
		elif match_quality == CultureEffects.MATCH_POOR:
			FamilyInitiative.add(terms, -1.0, "has no love for the work")
		if household.young_children + household.older_children > 0:
			FamilyInitiative.add(terms, 0.75, "has children to pass it to")
		else:
			FamilyInitiative.add(terms, -0.5, "has no children to pass it to")
		if household.lifecycle_stage == Household.LIFECYCLE_OLD_COUPLE:
			FamilyInitiative.add(terms, -2.0, "is old")
		var feeling: int = HouseholdMemory.get_disposition(master, household.id) + HouseholdMemory.get_disposition(household, master.id)
		if feeling != 0:
			FamilyInitiative.add(terms, 0.25 * feeling, "is on good terms with the master" if feeling > 0 else "is on bad terms with the master")
		found.append({"household": household, "score": FamilyInitiative.sum(terms), "terms": terms})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["household"].id < b["household"].id if is_equal_approx(float(a["score"]), float(b["score"])) else float(a["score"]) > float(b["score"]))
	return found

static func choose_pupil(city: City, id: int) -> bool:
	var record: Dictionary = get_part(city, "master")
	if record.is_empty() or str(record["teach"]) != PUPIL or int(record["pupil"]) >= 0:
		return false
	var candidates: Array = get_candidates(city)
	if not candidates.any(func(entry: Dictionary) -> bool: return entry["household"].id == id):
		return false
	record["pupil"] = id
	var pupil: Household = city.get_household_by_id(id)
	city.social.adjust_trust(pupil, EconomyBalance.MASTER_CHOSEN, "chosen to learn from the master")
	# The other likely families wanted it too, if they are the kind to want things.
	for entry: Dictionary in candidates:
		var other: Household = entry["household"]
		if other.id != id and float(entry["score"]) > 0.0 and HouseholdCharacter.get_axis(other, HouseholdCharacter.AMBITION) > 0:
			HouseholdMemory.touch_tie(city, other, pupil, -1, "The town chose them over us to learn a craft")
			city.social.adjust_trust(other, -EconomyBalance.MASTER_PASSED_OVER, "passed over for the master's teaching")
	return true

# Whose hands are at the master's bench: the pupil, or every other family at the craft and those who came to learn.
static func get_pupils(city: City) -> Array[Household]:
	var record: Dictionary = get_part(city, "master")
	var pupils: Array[Household] = []
	if record.is_empty() or str(record["teach"]) == OWN:
		return pupils
	for household: Household in TownPetitions.get_ordered(city):
		if household.id == int(record["id"]) or CraftWays.holds(city, household, str(record["craft"])):
			continue
		if household.id == int(record["pupil"]) or (str(record["teach"]) == OPEN and ((record["class"] as Array).has(household.id) or is_at_craft(city, household, str(record["craft"])))):
			pupils.append(household)
	return pupils

static func get_months_to_teach(record: Dictionary) -> int:
	return EconomyBalance.MASTER_TEACH_MONTHS_OPEN if str(record["teach"]) == OPEN else EconomyBalance.MASTER_TEACH_MONTHS

# Taught openly, families who want to learn come of their own accord, the likeliest first, as places come free.
static func fill_class(city: City, record: Dictionary) -> void:
	var craft: String = str(record["craft"])
	var coming: Array = (record["class"] as Array).filter(func(id: int) -> bool: return city.get_household_by_id(id) != null and not CraftWays.holds(city, city.get_household_by_id(id), craft))
	if coming.size() < EconomyBalance.MASTER_CLASS:
		for entry: Dictionary in rank_learners(city):
			var household: Household = entry["household"]
			if coming.size() < EconomyBalance.MASTER_CLASS and float(entry["score"]) > 0.0 and not coming.has(household.id) and not is_at_craft(city, household, craft):
				coming.append(household.id)
	record["class"] = coming

static func teach(city: City, master: Household, record: Dictionary) -> void:
	var craft: String = str(record["craft"])
	if str(record["teach"]) != OWN and int(record["pupil"]) >= 0 and city.get_household_by_id(int(record["pupil"])) == null:
		record["pupil"] = -1
	if str(record["teach"]) == OPEN:
		fill_class(city, record)
	# Not told whom to teach, the master picks someone it likes.
	elif str(record["teach"]) == PUPIL and int(record["pupil"]) < 0 and city.construction.day - int(record["came"]) >= EconomyBalance.MASTER_CHOOSES_DAYS:
		var candidates: Array = get_candidates(city)
		if not candidates.is_empty():
			choose_pupil(city, candidates[0]["household"].id)
	if int(record["unpaid"]) >= EconomyBalance.MASTER_UNPAID_LEAVES or not is_at_craft(city, master, craft) or master.short_days_this_month >= HouseholdMigration.HARDSHIP_SHORTAGE_DAYS:
		return
	for pupil: Household in get_pupils(city):
		if pupil.short_days_this_month >= HouseholdMigration.HARDSHIP_SHORTAGE_DAYS:
			continue
		var key: String = str(pupil.id)
		var months: int = int((record["taught"] as Dictionary).get(key, 0)) + 1
		record["taught"][key] = months
		pupil.proficiency[craft] = maxf(HouseholdEconomy.get_level(pupil, craft), HouseholdEconomy.ESTABLISHED * float(months) / float(get_months_to_teach(record)))
		pass_on_values(city, master, pupil)
		if months % EconomyBalance.MASTER_TIE_MONTHS == 0:
			HouseholdMemory.touch_tie(city, pupil, master, 1, "They taught us their craft")
			HouseholdMemory.touch_tie(city, master, pupil, 1, "They learned well from us")
		if months >= get_months_to_teach(record):
			CraftWays.give(city, pupil, craft, master.id)
			(record["taught"] as Dictionary).erase(key)
			(record["class"] as Array).erase(pupil.id)
			city.settlement.record("way_learned_%s_%d" % [craft, pupil.id], "%s had learned the %s's trade as %s works it" % [FamilyNames.get_full(city, pupil), CraftWays.name_craft(craft), FamilyNames.get_full(city, master)])

# A craft comes with its people's ways: a pupil takes on, slowly, a value of the master's it doesn't hold.
static func pass_on_values(city: City, master: Household, pupil: Household) -> void:
	var theirs: Array = HouseholdCharacter.get_held_values(master).filter(func(value: String) -> bool: return CultureValues.get_category_of(value) != "" and CultureValues.get_category_of(value) != CultureValues.CATEGORY_CALLING and HouseholdCharacter.get_strength(master, value) > 0 and HouseholdCharacter.get_strength(pupil, value) == 0)
	if theirs.is_empty():
		return
	theirs.sort()
	HouseholdMemory.add_evidence(city, pupil, theirs[pupil.id % theirs.size()], EconomyBalance.MASTER_EVIDENCE, "Years at a master's bench")

# A pupil's hands are partly at the master's bench (HouseholdEconomy.get_output_factor).
static func get_output_factor(city: City, household: Household) -> float:
	var record: Dictionary = get_part(city, "master")
	return EconomyBalance.MASTER_PUPIL_OUTPUT if not record.is_empty() and (int(record["pupil"]) == household.id or (record["class"] as Array).has(household.id)) and not CraftWays.holds(city, household, str(record["craft"])) else 1.0

static func add_term(city: City, household: Household, occupation: String, terms: Array) -> void:
	if is_bound(city, household) and opens(city, occupation):
		FamilyInitiative.add(terms, EconomyBalance.MASTER_WORK_WEIGHT, "it came here to do this work")

# --- Staying or going --------------------------------------------------------------------------------------

# Whether a family that holds a way would stay if it could go: {"score" (0 or more stays), "terms"}.
static func get_mood(city: City, household: Household) -> Dictionary:
	var terms: Array = []
	var record: Dictionary = get_part(city, "master") if is_bound(city, household) else {}
	FamilyInitiative.add(terms, -EconomyBalance.MASTER_ROAD, "there is always another town")
	if not record.is_empty():
		if int(record["unpaid"]) > 0:
			FamilyInitiative.add(terms, -1.5, "its keep goes unpaid")
		elif str(record["keep"]) == GENEROUS:
			FamilyInitiative.add(terms, 0.75, "it is well kept")
		if str(record["teach"]) == OWN:
			FamilyInitiative.add(terms, 0.5, "its secrets are its own")
		# Some hold that a craft is kept, and some that it is taught.
		var gives: int = HouseholdCharacter.get_strength(household, "teachers") - HouseholdCharacter.get_strength(household, "keepers_of_craft")
		if gives != 0 and str(record["teach"]) != PUPIL:
			var suits: bool = (gives > 0) == (str(record["teach"]) == OPEN)
			FamilyInitiative.add(terms, 0.5 * absi(gives) * (1 if suits else -1), "it may treat its craft as it thinks right" if suits else "it is made to treat its craft as it thinks wrong")
		if bool(record["gift"]):
			FamilyInitiative.add(terms, EconomyBalance.MASTER_GIFT_WEIGHT, "the town has honoured it")
	if get_part(city, "held").has(str(household.id)):
		FamilyInitiative.add(terms, -2.0, "it was forbidden to go")
	if is_homeless(household):
		FamilyInitiative.add(terms, -1.5, "it has no home here")
	if household.trust != 0:
		FamilyInitiative.add(terms, 0.5 * household.trust, "it trusts the town" if household.trust > 0 else "it does not trust the town")
	if household.contentment > 0:
		FamilyInitiative.add(terms, 0.25 * household.contentment, "it is content here")
	if household.hardship_points > 0:
		FamilyInitiative.add(terms, -0.5 * household.hardship_points, "life here is hard")
	var friends: int = 0
	var enemies: int = 0
	var kin: int = 0
	for other: Household in city.households:
		if other == household:
			continue
		var feeling: int = HouseholdMemory.get_disposition(household, other.id) + HouseholdMemory.get_disposition(other, household.id)
		friends += 1 if feeling > 0 else 0
		enemies += 1 if feeling < 0 else 0
		kin += 1 if HouseholdMemory.is_kin(household, other) else 0
	if friends > 0:
		FamilyInitiative.add(terms, 0.4 * mini(friends, 4), "it has friends here")
	if enemies > 0:
		FamilyInitiative.add(terms, -0.4 * mini(enemies, 4), "some here resent it")
	if kin > 0:
		FamilyInitiative.add(terms, 1.0 * mini(kin, 3), "its children have homes here")
	var held: Array = CraftWays.get_held(city, household)
	if not held.is_empty():
		if held.any(func(craft: String) -> bool: return works_at(city, household, craft)):
			FamilyInitiative.add(terms, 0.75, "it has its craft to live by")
			if held.any(func(craft: String) -> bool: return TownOrders.is_on(city) and TownOrders.makes(craft, str(TownOrders.get_order(city).get("good", "")))):
				FamilyInitiative.add(terms, 0.5, "the town buys its work")
		else:
			FamilyInitiative.add(terms, -1.5, "it has no place to work its craft")
	var fit: Dictionary = TownPetitions.get_value_fit(city, household)
	var shared: int = (fit["shared"] as Array).size() - (fit["clashing"] as Array).size()
	if shared != 0:
		FamilyInitiative.add(terms, 0.25 * clampi(shared, -3, 3), "it thinks as the town does" if shared > 0 else "the town's ways are strange to it")
	return {"score": FamilyInitiative.sum(terms), "terms": terms}

static func leave(city: City, household: Household, how: String) -> void:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var name: String = FamilyNames.get_full(city, household)
	var alone: Array = CraftWays.get_held(city, household).filter(func(craft: String) -> bool: return CraftWays.get_holders(city, craft).size() == 1)
	if is_bound(city, household):
		state.erase("master")
	if int(get_part(city, "bid").get("id", -1)) == household.id:
		state.erase("bid")
	get_part(city, "held").erase(str(household.id))
	state["news"] = "%s %s%s" % [name, how, "." if alone.is_empty() else ", and took the %s's way with it. No one here had learned it." % CraftWays.name_craft(alone[0])]
	city.settlement.record("holder_left_%d" % household.id, "%s %s" % [name, how])
	TownPetitions.send_on(city, household, "left_for_work_households")

# The freedom of the town: some months' keep at once, before its years are up.
static func give_gift(city: City) -> bool:
	var record: Dictionary = get_part(city, "master")
	var master: Household = get_master(city)
	if master == null or bool(record["gift"]) or TownLedger.get_community(city, "food") < get_gift_cost(city, master):
		return false
	pay_gift(city, master)
	record["gift"] = true
	return true

static func get_gift_cost(city: City, household: Household) -> int:
	return get_keep_cost(city, household.total_population, PLAIN) * EconomyBalance.MASTER_GIFT_MONTHS

static func pay_gift(city: City, household: Household) -> void:
	TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + get_gift_cost(city, household))
	city.social.adjust_trust(household, 0.5, "the town honoured its craft")
	for other: Household in city.households:
		var minds: int = HouseholdCharacter.get_strength(other, "egalitarian")
		if other != household and minds > 0:
			city.social.adjust_trust(other, -EconomyBalance.MASTER_PASSED_OVER * float(minds), "gifts for one family")

# --- Other towns send for them -------------------------------------------------------------------------------

static func watch_bids(city: City) -> void:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var bid: Dictionary = get_part(city, "bid")
	if not bid.is_empty():
		if city.get_household_by_id(int(bid["id"])) == null:
			state.erase("bid")
		elif city.construction.day >= int(bid["until"]):
			answer_bid(city, "choose")
		return
	if city.construction.day - int(state.get("last_bid", -EconomyBalance.BID_EVERY_DAYS)) < EconomyBalance.BID_EVERY_DAYS:
		return
	# The master's own years are promised; everyone else's are their own.
	var wanted: Array = []
	for craft: String in CraftWays.get_ways(city):
		for household: Household in CraftWays.get_holders(city, craft):
			if not is_bound(city, household) and HouseholdEconomy.get_level(household, craft) >= HouseholdEconomy.ESTABLISHED:
				wanted.append({"id": household.id, "craft": craft, "level": HouseholdEconomy.get_level(household, craft)})
	var rng: RandomNumberGenerator = make_rng(city, "bid")
	if wanted.is_empty() or rng.randf() >= EconomyBalance.BID_CHANCE * float(mini(wanted.size(), EconomyBalance.WAY_COMMON_HOLDERS)):
		return
	wanted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"] if is_equal_approx(a["level"], b["level"]) else a["level"] > b["level"])
	var towns: Array = NationTrade.get_towns(city) if NationTrade.is_on(city) else []
	state["bid"] = {"id": wanted[0]["id"], "craft": wanted[0]["craft"], "town": "A town downriver" if towns.is_empty() else str(towns[rng.randi_range(0, towns.size() - 1)].get("name", "Another town")), "until": city.construction.day + EconomyBalance.BID_DAYS}
	state["last_bid"] = city.construction.day

# "match": as good an offer from the community; "choose": the family's own affair; "forbid": it may not go.
static func answer_bid(city: City, choice: String) -> bool:
	var state: Dictionary = ProductLines.get_table(city, KEY)
	var bid: Dictionary = get_part(city, "bid")
	var household: Household = null if bid.is_empty() else city.get_household_by_id(int(bid["id"]))
	if household == null:
		return false
	var name: String = FamilyNames.get_full(city, household)
	match choice:
		"match":
			if TownLedger.get_community(city, "food") < get_gift_cost(city, household):
				return false
			pay_gift(city, household)
			household.contentment = mini(EconomyBalance.MAX_CONTENTMENT, household.contentment + 1)
			state["news"] = "%s stays: the town matched what %s offered." % [name, bid["town"]]
		"forbid":
			if not state.has("held"):
				state["held"] = {}
			state["held"][str(household.id)] = city.construction.day
			household.contentment = maxi(0, household.contentment - 2)
			city.social.adjust_trust(household, -EconomyBalance.BID_FORBIDDEN, "forbidden to leave")
			for other: Household in city.households:
				var minds: int = HouseholdCharacter.get_strength(other, "self_governing") + HouseholdCharacter.get_strength(other, "free_spirited")
				if other != household and minds > 0:
					city.social.adjust_trust(other, -EconomyBalance.BID_FORBIDDEN * 0.5 * float(minds), "a family forbidden to leave")
			state["news"] = "%s was forbidden to go, and stays against its will." % name
		"choose":
			if float(get_mood(city, household)["score"]) < 0.0:
				leave(city, household, "went to %s, who had sent for it" % bid["town"])
				return true
			city.social.adjust_trust(household, 0.25, "left to choose for itself")
			state["news"] = "%s was sent for, and chose to stay." % name
		_:
			return false
	state.erase("bid")
	return true

static func make_rng(city: City, salt: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([city.founding_seed, int(city.tile.x), int(city.tile.y), int(city.resources.get("migration_month_index", 0)), "master", salt])
	return rng

# --- For the player ------------------------------------------------------------------------------------------

# {"do": "draft", "part", "steps"}, "send", "withdraw", "pupil" ("id"), "keep" ("keep"), "gift" or "bid" ("answer")
# (main.apply_city_action).
static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"draft":
			change_draft(city, str(option["part"]), int(option["steps"]))
		"send":
			send(city)
		"withdraw":
			withdraw(city)
		"pupil":
			choose_pupil(city, int(option["id"]))
		"keep":
			if not get_part(city, "master").is_empty() and str(option["keep"]) in [PLAIN, GENEROUS, STOPPED]:
				get_part(city, "master")["keep"] = str(option["keep"])
		"gift":
			give_gift(city)
		"bid":
			answer_bid(city, str(option["answer"]))

static func button(text: String, what: Dictionary) -> Dictionary:
	return {"text": text, "action": {"action": "town_master"}.merged(what)}

static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "Masters and their ways"}]
	if str(get_state(city).get("news", "")) != "":
		blocks.append({"kind": "text", "text": str(get_state(city)["news"])})
	if not get_part(city, "bid").is_empty() and city.get_household_by_id(int(get_part(city, "bid")["id"])) != null:
		blocks.append(get_bid_card(city))
	if get_master(city) != null:
		blocks.append(get_master_card(city))
	elif not get_part(city, "offer").is_empty():
		blocks.append(get_offer_card(city))
	else:
		blocks.append(get_draft_card(city))
	return blocks + CraftWays.get_cards(city)

static func stepper(label: String, value: String, part: String) -> Dictionary:
	return {"label": label, "value": value, "choice": true, "less": {"action": "town_master", "do": "draft", "part": part, "steps": -1}, "more": {"action": "town_master", "do": "draft", "part": part, "steps": 1}}

static func get_draft_card(city: City) -> Dictionary:
	var draft: Dictionary = get_draft(city)
	var craft: String = str(draft["craft"])
	if craft == "":
		return {"kind": "card", "title": "No master to send for", "lines": [get_blocker(city, draft)]}
	var at_it: int = city.households.filter(func(h: Household) -> bool: return works_at(city, h, craft)).size()
	var month: int = get_keep_cost(city, EconomyBalance.MASTER_PEOPLE, str(draft["keep"]))
	var lines: Array = [
		"No one here works at the %s's trade." % CraftWays.name_craft(craft) if at_it == 0 else "%s here work%s at the trade, by what they taught themselves." % [TownPetitions.plural(at_it, "family", "families"), "s" if at_it == 1 else ""],
		"%s. %s" % [TEACHING_NAMES[draft["teach"]], TEACHING_NOTES[draft["teach"]]],
		"Its keep: about %d food a month for %d years, %d in all. The first %d months, %d food, are handed over when it comes. The community holds %d." % [month, EconomyBalance.MASTER_DAYS / Calendar.DAYS_PER_YEAR, month * EconomyBalance.MASTER_DAYS / Calendar.DAYS_PER_MONTH, EconomyBalance.MASTER_LAID_BY_MONTHS, get_first_keep(city, str(draft["keep"])), TownLedger.get_community(city, "food")],
	]
	var timber: int = get_home_timber(city)
	if timber > 0:
		lines.append("No house stands empty for it. It would build one: about %d timber from the community, which holds %d." % [timber, TownLedger.get_community(city, "wood")])
	var blocker: String = get_blocker(city, draft)
	if blocker != "":
		lines.append(blocker)
	else:
		lines.append(describe_chance(city, draft))
	if ProductLines.is_line_trade(craft) and not ProductLines.has_work(city, craft):
		lines.append("As things stand there would be nothing here for it to work, or no one wanting it.")
	var steppers: Array = [stepper("Craft", CraftWays.name_craft(craft), "craft"), stepper("It teaches", {PUPIL: "one family", OPEN: "anyone", OWN: "no one"}[str(draft["teach"])], "teach"), stepper("Its keep", str(draft["keep"]), "keep")]
	var buttons: Array = [button("Send for a master", {"do": "send"}).merged({"enabled": blocker == ""})]
	# What it is and what stands in the way; the terms wait behind a click.
	var terms: Array = lines.slice(1)
	terms.erase(blocker)
	return {"kind": "card", "title": "Send for a master", "lines": ["A master from another town teaches a craft better than families can teach themselves.", lines[0]] + ([blocker] if blocker != "" else [describe_chance(city, draft)]), "steppers": steppers, "buttons": buttons, "more": {"id": "masters_terms", "title": "What it costs, and the terms", "lines": terms}, "muted": ["Where the community can't pay its keep, a family learning from it will if it has food to spare. Two months unpaid, it teaches no one, and leaves if it can't feed itself; half a year without a home, it leaves. Other masters hear of it. Hungry families will see it fed."]}

static func describe_chance(city: City, offer: Dictionary) -> String:
	var chance: Dictionary = get_chance(city, offer)
	if bool(chance["hungry"]):
		return "No master will come to a town where families go hungry."
	if chance.get("bare", false):
		return "No master will come until the community holds its first %d months' keep again: %d food." % [EconomyBalance.MASTER_LAID_BY_MONTHS, get_first_keep(city, str(offer["keep"]))]
	var percent: int = int(chance["percent"])
	return "A master may come %s." % ("within a few months" if percent >= 30 else ("within the year" if percent >= 12 else "in time, if at all"))

static func get_offer_card(city: City) -> Dictionary:
	var offer: Dictionary = get_part(city, "offer")
	return {"kind": "card", "title": "Word is out for a master: the %s's trade" % CraftWays.name_craft(offer["craft"]), "lines": [describe_chance(city, offer), "%s." % TEACHING_NAMES[offer["teach"]]], "buttons": [button("Take back the offer", {"do": "withdraw"})]}

static func describe_mood(city: City, household: Household) -> String:
	var mood: Dictionary = get_mood(city, household)
	var stays: bool = float(mood["score"]) >= 0.0
	var reasons: Array = FamilyInitiative.get_reasons(mood["terms"], stays, 3)
	return "As things stand it would %s%s." % ["stay" if stays else "go", "" if reasons.is_empty() else ": " + "; ".join(reasons)]

static func get_master_card(city: City) -> Dictionary:
	var record: Dictionary = get_part(city, "master")
	var master: Household = get_master(city)
	var craft: String = str(record["craft"])
	var lines: Array = []
	var buttons: Array = []
	if is_homeless(master):
		lines.append("It lodges where it can, and has no home yet. It will wait %d days more for one." % maxi(0, int(record["came"]) + EconomyBalance.MASTER_HOME_DAYS - city.construction.day))
	if not is_at_craft(city, master, craft):
		lines.append("It has no workplace yet, and teaches no one until it has.")
	match str(record["teach"]):
		OWN:
			lines.append("It keeps its secrets. Only its own children will learn them.")
		PUPIL when int(record["pupil"]) < 0:
			lines.append("Whom shall it teach? Left alone, it will choose for itself.")
			for entry: Dictionary in get_candidates(city):
				lines.append("%s: %s." % [FamilyNames.get_full(city, entry["household"]), describe_terms(entry["terms"])])
				buttons.append(button("Teach %s" % FamilyNames.get_full(city, entry["household"]), {"do": "pupil", "id": entry["household"].id}))
		_:
			var pupils: Array[Household] = get_pupils(city)
			for pupil: Household in pupils:
				lines.append("%s is learning: %d of %d months." % [FamilyNames.get_full(city, pupil), int((record["taught"] as Dictionary).get(str(pupil.id), 0)), get_months_to_teach(record)])
			if pupils.is_empty():
				lines.append("Its pupils have learned what it has to teach." if CraftWays.get_holders(city, craft).size() > 1 else "No one is learning from it.")
	lines.append(describe_mood(city, master))
	if city.get_household_by_id(int(record["paid_by"])) != null:
		lines.append("The community had too little, and %s paid its keep." % FamilyNames.get_full(city, city.get_household_by_id(int(record["paid_by"]))))
	if int(record["laid_by"]) > 0:
		lines.append("Its keep is paid for %d months more." % int(record["laid_by"]))
	if int(record["unpaid"]) > 0:
		var fed: bool = can_feed_itself(city, master)
		if int(record["unpaid"]) < EconomyBalance.MASTER_UNPAID_LEAVES:
			lines.append("Its keep went unpaid last month. Another such month and it %s." % ("teaches no one" if fed else "leaves"))
		else:
			lines.append("Its keep goes unpaid. It lives by its craft, and teaches no one.")
	if not bool(record["gift"]) and TownLedger.get_community(city, "food") >= get_gift_cost(city, master):
		buttons.append(button("Honour it: %d food" % get_gift_cost(city, master), {"do": "gift"}))
	for keep: String in [PLAIN, GENEROUS, STOPPED]:
		if keep != str(record["keep"]):
			buttons.append(button({PLAIN: "Plain keep", GENEROUS: "Generous keep", STOPPED: "Stop its keep"}[keep], {"do": "keep", "keep": keep}))
	return {"kind": "card", "title": "%s, master" % FamilyNames.get_full(city, master), "tag": "%d days left" % maxi(0, int(record["until"]) - city.construction.day), "lines": lines, "buttons": buttons, "columns": 1, "muted": ["The %s's trade. Its keep is %d food a month. Two months without it, and it teaches no one, or leaves if it can't feed itself." % [CraftWays.name_craft(craft), get_keep_cost(city, master.total_population, str(record["keep"]))]]}

static func describe_terms(terms: Array) -> String:
	return ", ".join(terms.map(func(term: Dictionary) -> String: return str(term["reason"]))) if not terms.is_empty() else "willing"

static func get_bid_card(city: City) -> Dictionary:
	var bid: Dictionary = get_part(city, "bid")
	var household: Household = city.get_household_by_id(int(bid["id"]))
	var alone: bool = CraftWays.get_holders(city, str(bid["craft"])).size() == 1
	var lines: Array = ["%s has need of a %s, and offers the family a house and a living." % [bid["town"], CraftWays.name_craft(bid["craft"])], describe_mood(city, household)]
	if alone:
		lines.append("No one else here holds that way of working. If it goes, the way goes.")
	var buttons: Array = []
	if TownLedger.get_community(city, "food") >= get_gift_cost(city, household):
		buttons.append(button("Match it: %d food" % get_gift_cost(city, household), {"do": "bid", "answer": "match"}))
	buttons.append_array([button("Let it choose", {"do": "bid", "answer": "choose"}), button("Forbid it to go", {"do": "bid", "answer": "forbid"})])
	return {"kind": "card", "title": "%s is sent for" % FamilyNames.get_full(city, household), "tag": "%d days" % maxi(0, int(bid["until"]) - city.construction.day), "lines": lines, "buttons": buttons, "columns": 1, "muted": ["Forbidden, it stays and resents it, and families who prize their freedom will take note."]}

# For the Overview: what won't wait.
static func get_warnings(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if not is_on(city):
		return cards
	if not get_part(city, "bid").is_empty() and city.get_household_by_id(int(get_part(city, "bid")["id"])) != null:
		var bid: Dictionary = get_bid_card(city)
		cards.append({"priority": 72, "title": bid["title"], "lines": bid["lines"], "buttons": bid["buttons"]})
	var record: Dictionary = get_part(city, "master")
	if get_master(city) == null:
		return cards
	var asks: bool = str(record["teach"]) == PUPIL and int(record["pupil"]) < 0
	var homeless: bool = is_homeless(get_master(city)) and city.construction.day - int(record["came"]) >= EconomyBalance.MASTER_WARN_DAYS
	if asks or homeless or int(record["unpaid"]) > 0 or int(record["until"]) - city.construction.day <= EconomyBalance.MASTER_WARN_DAYS:
		var card: Dictionary = get_master_card(city)
		cards.append({"priority": 68, "title": "The master asks whom to teach" if asks else ("The master goes unpaid" if int(record["unpaid"]) > 0 else "The master still has no home" if homeless else "The master's years are nearly up"), "lines": card["lines"], "buttons": card["buttons"]})
	return cards
