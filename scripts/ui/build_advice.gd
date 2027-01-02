class_name BuildAdvice
extends RefCounted

# What the strip under the map tells a player who plans the town (BuildStrip): what the town is short of and why, whether one
# more would help, who there is to take it, and what it costs beside what the store holds. Owner, 2027-01-01, after three
# months of planning a town: "I didn't really understand what I needed, how much, or if I had the resources to build it."
# The strip shows it by signs (owner, the same day: "less is more"): a bar for "part", a number for "count"; the words are for
# a player who points at a button. It reads the same figures as the side panel (FamilyInitiative, SidebarOverviewPage), and decides nothing.

const FOOD_KINDS: Array[String] = ["farm", "fisher", "hunter"]
# Said of wood and food that will last, as the side panel's winter row does.
const WOOD_ENOUGH: float = 1.25
const FOOD_ENOUGH: float = 1.0
# More than this at once is no advice.
const MOST: int = 3

const LACKING: String = "lacking"
const ENOUGH: String = "enough"
const QUIET: String = ""
const NO_PART: float = -1.0

# {"state", "part" (how far the need is met, 0 to 1; NO_PART where there is no telling), "count" (how many more would meet
# it, 0 for none), "why" (a sentence or two)} for a kind of FoundingStakes.get_kinds.
static func read(city: City, kind: String) -> Dictionary:
	if kind == FoundingStakes.HOME:
		return read_homes(city)
	if FoundingStakes.is_common(kind):
		return read_common(city, kind)
	if FOOD_KINDS.has(kind):
		return read_food(city, kind)
	match kind:
		"woodcutter":
			return read_wood(city)
		"toolmaker":
			return read_tools(city)
		"herder":
			var lacks: bool = FamilyInitiative.get_unmet_need(city, "wool") != ""
			return {"state": QUIET, "part": NO_PART, "count": 0, "why": "A fold gives wool for clothes. The town has too little, but can do without." if lacks else "A fold gives wool for clothes, which a town can do without."}
	return {"state": QUIET, "part": NO_PART, "count": 0, "why": ""}

static func count_stakes(city: City, kind: String) -> int:
	# Where the player builds (FounderBuilds), what is going up or stands empty with no one to it yet.
	if FounderBuilds.is_on(city):
		return FounderBuilds.count_empty_houses(city) if kind == FoundingStakes.HOME else FounderBuilds.get_open(city).filter(func(open: Dictionary) -> bool: return BuildingTiers.get_base_type(open["type"]) == kind).size()
	if kind == FoundingStakes.HOME:
		return city.construction.get_open_plots().size()
	return FoundingStakes.get_list(city, "stakes").filter(func(stake: Dictionary) -> bool: return BuildingTiers.get_base_type(stake["type"]) == kind).size()

static func read_homes(city: City) -> Dictionary:
	var without: int = 0
	var grown: int = 0
	for household: Household in city.households:
		if household.housing_status != Household.RESIDENCE_HOUSED and city.construction.get_home_project_for(household.id) == null:
			without += 1
		elif household.can_form_new_family():
			grown += 1
	var staked: int = count_stakes(city, FoundingStakes.HOME)
	var standing: int = city.get_empty_house_building_ids().size()
	var needed: int = without + (grown if standing == 0 else 0)
	var wanted: int = maxi(0, needed - staked)
	var spare: int = maxi(0, staked - needed)
	if wanted > 0:
		var who: Array[String] = []
		if without > 0:
			who.append("%s no home" % count_families(without, "has", "have"))
		if grown > 0:
			who.append("%s a grown child ready to set up house" % count_families(grown, "has", "have"))
		return {"state": LACKING, "part": 1.0 - minf(1.0, float(wanted) / city.households.size()), "count": wanted, "why": "%s%s." % [UiKit.capital(" and ".join(who)), ", with %s %s" % [count_of(staked, "home"), "going up" if FounderBuilds.is_on(city) else "staked"] if staked > 0 else ""]}
	# A stake is ground, not a house: newcomers want one standing.
	if standing == 0 and city.petitions.any(func(record: Dictionary) -> bool: return str(record["kind"]) == TownPetitions.SETTLER):
		return {"state": LACKING, "part": float(city.households.size()) / (city.households.size() + 1), "count": 1, "why": "Every family here has a home, but another would settle if a house stood empty."} if FounderBuilds.is_on(city) else {"state": LACKING, "part": float(city.households.size()) / (city.households.size() + 1), "count": 1, "why": "Every family here has a home, but another would settle if a house stood empty. %s Its card, on the right, has one built%s." % ["A stake only marks the ground." if staked > 0 else "", " on your stake" if staked > 0 else ""]}
	if without > 0 or grown > 0 and standing == 0:
		return {"state": ENOUGH, "part": 1.0, "count": 0, "why": ("A house is going up for every family that needs one%s." if FounderBuilds.is_on(city) else "A place is staked for every family that needs one%s.") % (", and %d more" % spare if spare > 0 else "")}
	return {"state": ENOUGH, "part": 1.0, "count": 0, "why": "Every family has a home.%s" % (" Your %s for the next family." % (("spare house waits" if spare == 1 else "%d spare houses wait" % spare) if FounderBuilds.is_on(city) else "spare stake waits" if spare == 1 else "%d spare stakes wait" % spare) if spare > 0 else "")}

static func read_food(city: City, kind: String) -> Dictionary:
	var coverage: float = FamilyInitiative.get_food_coverage(city)
	var months: int = FamilyInitiative.SURVIVAL_HORIZON_DAYS / Calendar.DAYS_PER_MONTH
	if is_inf(coverage) or coverage >= FOOD_ENOUGH:
		return {"state": ENOUGH, "part": 1.0, "count": 0, "why": "The store and the work under way will feed the town for the next %d months." % months}
	# What is missing, against what one more place would bring by hand in that time.
	var eats: float = float(city.get_food_consumption_for_population(city.get_total_population())) * FamilyInitiative.SURVIVAL_HORIZON_DAYS
	var hand: String = kind if FounderBuilds.is_on(city) else FoundingStakes.get_built_type(kind)
	var brings: float = float(city.get_base_building_output_amount(hand)) * FamilyInitiative.get_season_days(city, hand)
	var more: int = count_more((FOOD_ENOUGH - coverage) * eats, brings)
	return {"state": LACKING, "part": coverage / FOOD_ENOUGH, "count": more, "why": "The store and the work under way cover %d%% of what the town will eat in the next %d months. %s" % [floori(coverage * 100.0), months, say_more(more)]}

static func read_wood(city: City) -> Dictionary:
	var ahead: Dictionary = SidebarOverviewPage.get_wood_ahead(city)
	var part: float = float(ahead["part"])
	if part >= WOOD_ENOUGH:
		return {"state": ENOUGH, "part": 1.0, "count": 0, "why": "There is wood enough, in store and coming, to last the winter." if not is_inf(part) else "The town has little use for more wood now."}
	var days: int = Calendar.DAYS_PER_YEAR - (city.get_day_of_year() - 1)
	var brings: float = float(city.get_base_building_output_amount("woodcutter" if FounderBuilds.is_on(city) else FoundingStakes.get_built_type("woodcutter"))) * days
	var more: int = count_more(float(ahead["need"]) * WOOD_ENOUGH - float(ahead["held"]) - float(ahead["coming"]), brings)
	return {"state": LACKING, "part": part / WOOD_ENOUGH, "count": more, "why": "Wood in store and coming is %d%% of what the town needs to winter's end. %s" % [floori(part * 100.0), say_more(more)]}

static func read_tools(city: City) -> Dictionary:
	var held: int = int(city.resources["tools"])
	if FamilyInitiative.count_producers(city, TownInfluence.ACTIVITY_TOOLS) > 0:
		return {"state": ENOUGH, "part": 1.0, "count": 0, "why": "%s in store, and a family makes more." % count_of(held, "tool")}
	if FamilyInitiative.get_shortage(city, TownInfluence.ACTIVITY_TOOLS) > 0.0:
		return {"state": LACKING, "part": 0.0, "count": 1, "why": "No one makes tools, and the %d in store won't last the season. One toolmaker is enough." % held}
	return {"state": QUIET, "part": NO_PART, "count": 0, "why": "No one makes tools. The %d in store will last the season, but proper workplaces wear them out." % held}

static func read_common(city: City, kind: String) -> Dictionary:
	if TownCommissions.is_commissioned(city, kind):
		return {"state": ENOUGH, "part": NO_PART, "count": 0, "why": "One is already on the way."}
	for need: Dictionary in TownCommissions.get_needs(city):
		if str(need["work"]) == kind:
			return {"state": LACKING, "part": NO_PART, "count": 1, "why": "%s asks for one: %s" % [city.get_household_label(int(need["household"])), lower_first(str(need["why"]))]}
	return {"state": QUIET, "part": NO_PART, "count": 0, "why": "No one has asked for one."}

# How many more at such work would cover what is missing; one over MOST stands for any more than that.
static func count_more(missing: float, brings: float) -> int:
	return clampi(ceili(missing / maxf(brings, 1.0)), 1, MOST + 1)

static func say_more(more: int) -> String:
	if more == 1:
		return "One more family at it would cover that, here or at other such work."
	return "It would take %s more families at such work." % ("two" if more == 2 else "three" if more == 3 else "more than three")

# --- Who there is to do it ---------------------------------------------------------------------------------------

static func count_free(city: City) -> int:
	return city.households.filter(func(household: Household) -> bool: return household.labor_capacity > 0 and FamilyInitiative.get_holding(city, household) == null and not city.construction.is_promised_to_workplace(household.id)).size()

# --- What it costs ------------------------------------------------------------------------------------------------

# What the town's store has left of a good, once the sites under way have had theirs.
static func get_free(city: City, good: String) -> int:
	return maxi(0, TownLedger.get_community(city, good) - int(city.construction.get_committed_materials().get(good, 0)))

static func say_goods(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for good: String in goods:
		if int(goods[good]) > 0:
			parts.append(count_of(int(goods[good]), "tool") if good == "tools" else "%d %s" % [int(goods[good]), good.replace("_", " ")])
	return " and ".join(parts)

# {"text", "is_short", "goods" [{"good", "takes", "free"}]}: what it takes, beside what the town's store has free.
static func read_cost(city: City, kind: String) -> Dictionary:
	var material: String = city.construction.resolve_material(kind, ConstructionProject.REQUESTED_BY_PLAYER, "") if FoundingStakes.is_common(kind) else EconomyBalance.MATERIAL_TIMBER
	var is_built: bool = FounderBuilds.is_on(city) and not FoundingStakes.is_common(kind)
	var cost: Dictionary = FounderBuilds.get_cost(city, kind) if is_built else EconomyBalance.get_build_cost(kind, material)
	var held: Array[String] = []
	var goods: Array[Dictionary] = []
	var is_short: bool = false
	for good: String in cost:
		if int(cost[good]) > 0:
			var free: int = get_free(city, good)
			goods.append({"good": good, "takes": int(cost[good]), "free": free})
			held.append(count_of(free, "tool") if good == "tools" else "%d %s" % [free, good.replace("_", " ")])
			is_short = is_short or free < int(cost[good])
	if held.is_empty():
		return {"text": "It takes nothing from the store.", "is_short": false, "goods": goods}
	var beside: String = "%s; the store has %s free" % [say_goods(cost), " and ".join(held)]
	if is_built:
		return {"text": "It takes %s.%s" % [beside, " It will wait for the rest." if is_short else ""], "is_short": is_short, "goods": goods}
	if kind == FoundingStakes.HOME:
		return {"text": "A house takes %s.%s" % [beside, " Until it can spare that, a family puts up a hut, which costs nothing." if is_short else ""], "is_short": is_short, "goods": goods}
	if FoundingStakes.is_common(kind):
		return {"text": "It takes %s.%s" % [beside, " It will wait for the rest." if is_short else ""], "is_short": is_short, "goods": goods}
	return {"text": "It starts as hand work, which costs nothing. The family may build it up later for %s." % beside, "is_short": false, "goods": [] as Array[Dictionary]}

# --- In a line ---------------------------------------------------------------------------------------------------

# For a player who points at a kind's button: why, who and how much.
static func tell(city: City, kind: String) -> String:
	var advice: Dictionary = read(city, kind)
	var parts: Array[String] = [str(advice["why"])]
	if kind != FoundingStakes.HOME and not FoundingStakes.is_common(kind):
		var waiting: int = count_stakes(city, kind)
		if waiting > 0 and FounderBuilds.is_on(city):
			parts.append("%s no one to work it yet." % ("One place has" if waiting == 1 else "%d places have" % waiting))
		elif waiting > 0:
			parts.append("%s no one has taken." % ("You have a stake for it that" if waiting == 1 else "You have %d stakes for it that" % waiting))
		# A stake nobody is free for waits, and a planner has to know that.
		if count_free(city) == 0:
			parts.append("Every family has work already, so a new place waits for a newcomer, a grown child, or a change of trade.")
	parts.append(str(read_cost(city, kind)["text"]))
	return " ".join(parts.filter(func(part: String) -> bool: return part != "").map(UiKit.capital))

# What the town lacks most, in the order a town can least do without. {"kind", "title"}
static func find_most_needed(city: City) -> Dictionary:
	var kinds: Array[String] = FoundingStakes.get_kinds(city)
	var eaten: String = get_food_kind(kinds)
	if kinds.has("woodcutter") and FounderBuilds.is_out_of_wood(city):
		return {"kind": "woodcutter", "title": "Most needed: wood"}
	for kind: String in [eaten, FoundingStakes.HOME, "woodcutter", "toolmaker"] + TownCommissions.WORKS:
		if kinds.has(kind) and read(city, kind)["state"] == LACKING:
			var what: String = "food" if kind == eaten else str({FoundingStakes.HOME: "homes", "woodcutter": "wood", "toolmaker": "tools"}.get(kind, FoundingStakes.name_kind(kind)))
			return {"kind": kind, "title": "Most needed: %s" % what}
	return {"kind": "", "title": "Nothing is lacking"}

# The one that speaks for all that feeds a town: a field, or where none can be had whatever else there is.
static func get_food_kind(kinds: Array[String]) -> String:
	for kind: String in FOOD_KINDS:
		if kinds.has(kind):
			return kind
	return ""

static func count_families(count: int, one: String, more: String) -> String:
	return "1 family %s" % one if count == 1 else "%d families %s" % [count, more]

static func count_of(count: int, what: String) -> String:
	return "%d %s%s" % [count, what, "" if count == 1 else "s"]

static func lower_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)
