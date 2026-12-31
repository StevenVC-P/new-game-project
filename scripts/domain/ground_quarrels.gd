class_name GroundQuarrels
extends RefCounted

# The quarrels over ground that each way of planning a town brings (WhoPlans; docs/BUILD_THE_TOWN.md). They come from what
# happened on the map, and wait for the player: one at a time, two a year at most, and silence is an answer.
#
# Where the player plans:
# - UNASKED: a family that holds with governing itself tired of waiting and built where it liked (FoundingStakes.build_own);
# - POORER: a family took ground much worse than its own choice, while another got what it wanted (FoundingStakes.feel).
# Where the families plan:
# - SPOT: two families without a home want the same ground, and the one that marked it first needs it less;
# - GIVER: the town's common work would stand at the door of a family that holds its ground dear (TownCommissions.site).
#
# Settling one by the player's word moves the town's way toward a plan, letting the families have theirs moves it back
# (WAYS). One that ends badly between two families is a cause of quarrel between their lines for good (GreatQuarrels).
#
# In City.founding: "quarrel" (the open one: {"kind", "day", "a", "b" (household ids), ...}), "settled" [{"kind", "how",
# "day"}], "loose" (how many times building without leave was let stand: every family waits a day less for each), "told"
# (families that were made to pay or pull down, who wait like anyone), "promised" (families that build their next where they
# like), "owed" {family: food still owed to the common store}, "bad_ground" [{"a", "b" (lines), "over"}] and "news" {"day", "text"}.

const PART: String = "ground_quarrels"
# How much goodwill between two families (get_peace) settles a thing without a word from anyone.
const PEACEFUL: float = 1.0
const ACTION: String = "ground_quarrel"
const UNASKED: String = "unasked"
const POORER: String = "poorer"
const SPOT: String = "spot"
const GIVER: String = "giver"
const PLANNED_KINDS: Array[String] = [UNASKED, POORER]
const ANSWERS: Dictionary = {UNASKED: ["stand", "down", "pay"], POORER: ["good", "move", "promise", "plan"], SPOT: ["first", "need", "leave"], GIVER: ["take", "ask", "without"]}
# What silence comes to.
const SILENCE: Dictionary = {UNASKED: "stand", POORER: "plan", SPOT: "leave", GIVER: "ask"}
# Toward a plan (1), or toward each for itself.
const WAYS: Dictionary = {"stand": -1.0, "down": 1.0, "pay": 0.5, "good": 0.5, "move": -1.0, "promise": -1.0, "plan": 1.0, "first": 1.0, "need": 1.0, "leave": -1.0, "take": 1.0, "ask": -0.5, "without": -1.0}
# Who among the others holds with an answer, and who against it.
const HELD_FOR: Dictionary = {
	"stand": ["self_governing", "free_spirited", "private_holdings"], "down": ["lawful", "deferential", "hierarchical"], "pay": ["negotiation", "communal_labor", "common_stores"],
	"good": ["charitable", "sharing", "common_stores"], "move": ["negotiation", "honor_bound", "self_governing"], "promise": ["negotiation", "honor_bound", "self_governing"], "plan": ["deferential", "lawful", "hierarchical"],
	"first": ["respect_for_holdings", "private_holdings", "lawful"], "need": ["sharing", "charitable", "egalitarian"], "leave": ["self_governing", "self_reliant", "free_spirited"],
	"take": ["common_stores", "communal_labor", "hierarchical"], "ask": ["negotiation", "charitable", "peaceable"], "without": ["private_holdings", "self_governing", "respect_for_holdings"],
}
const HELD_AGAINST: Dictionary = {"stand": "down", "down": "stand", "first": "need", "need": "first", "take": "without", "plan": "good"}

static func is_on(city: City) -> bool:
	return WhoPlans.is_on(city) and city.settlement.stage < SettlementStage.TOWN and WholeWorld.has_part(city, PART)

static func get_open(city: City) -> Dictionary:
	return city.founding.get("quarrel", {})

static func can_open(city: City) -> bool:
	if not is_on(city) or not get_open(city).is_empty() or city.construction.day < EconomyBalance.GROUND_QUARREL_FROM:
		return false
	var lately: int = 0
	for one: Dictionary in city.founding.get("settled", []):
		if city.construction.day - int(one["day"]) < EconomyBalance.GROUND_QUARREL_REST:
			return false
		lately += 1 if city.construction.day - int(one["day"]) < Calendar.DAYS_PER_YEAR else 0
	return lately < EconomyBalance.GROUND_QUARRELS_A_YEAR

static func open(city: City, kind: String, quarrel: Dictionary) -> void:
	quarrel["kind"] = kind
	quarrel["day"] = city.construction.day
	city.founding["quarrel"] = quarrel
	city.decisions_opened += 1

static func get_days_left(city: City) -> int:
	return int(get_open(city)["day"]) + EconomyBalance.GROUND_QUARREL_DAYS - city.construction.day

# --- How they come ------------------------------------------------------------------------------------------------

# Once a day, after the stakes (City.get_day_parts).
static func advance_day(city: City) -> void:
	if not WhoPlans.is_on(city):
		return
	collect(city)
	forget_gone(city)
	var quarrel: Dictionary = get_open(city)
	if not quarrel.is_empty():
		if not is_live(city, quarrel):
			drop(city)
		elif get_days_left(city) <= 0:
			answer(city, SILENCE[quarrel["kind"]], true)
		return
	if not WhoPlans.is_planned(city) or not can_open(city):
		return
	var found: Dictionary = find_unasked(city)
	if not found.is_empty():
		open(city, UNASKED, found)
		return
	found = find_poorer(city)
	if not found.is_empty():
		open(city, POORER, found)

# A new family can be given the number of one that has left, and mustn't inherit what was promised to it or held against it.
static func forget_gone(city: City) -> void:
	for key: String in ["promised", "told", "suited"]:
		if city.founding.has(key):
			city.founding[key] = (city.founding[key] as Array).filter(func(id: int) -> bool: return city.get_household_by_id(id) != null)
	for key: String in ["grounds", "unasked"]:
		if city.founding.has(key):
			city.founding[key] = (city.founding[key] as Array).filter(func(record: Dictionary) -> bool: return city.get_household_by_id(int(record["household"])) != null)

# What families owe the common store for ground they took, paid as they have food to spare.
static func collect(city: City) -> void:
	var owed: Dictionary = city.founding.get("owed", {})
	for id: int in owed.keys():
		var household: Household = city.get_household_by_id(id)
		var held: int = 0 if household == null else TownLedger.get_share(household, "food")
		var paid: int = clampi(held - EconomyBalance.GROUND_FOOD_KEPT, 0, int(owed[id]))
		if paid > 0:
			TownLedger.set_share(household, "food", held - paid)
			owed[id] = int(owed[id]) - paid
		if household == null or int(owed[id]) <= 0:
			owed.erase(id)

# Both families are still here, and what they quarrel over still stands to be settled.
static func is_live(city: City, quarrel: Dictionary) -> bool:
	if not is_on(city) or PLANNED_KINDS.has(quarrel["kind"]) != WhoPlans.is_planned(city) or city.get_household_by_id(int(quarrel["a"])) == null:
		return false
	match quarrel["kind"]:
		POORER:
			return city.get_household_by_id(int(quarrel["b"])) != null
		SPOT:
			for side: String in ["a", "b"]:
				var household: Household = city.get_household_by_id(int(quarrel[side]))
				if household == null or household.housing_status == Household.RESIDENCE_HOUSED:
					return false
		GIVER:
			return not get_commission(city, quarrel).is_empty()
	return true

static func drop(city: City) -> void:
	var quarrel: Dictionary = get_open(city)
	if quarrel["kind"] == SPOT:
		city.construction.set_occupied(TownLogistics.footprint(quarrel["tile"], quarrel["size"]), false)
		city.logistics.mark_layout_changed()
	city.founding.erase("quarrel")

# The last to build without leave, while it is still building: a thing that stands can only be let stand.
static func find_unasked(city: City) -> Dictionary:
	var records: Array = city.founding.get("unasked", [])
	for i in range(records.size() - 1, -1, -1):
		var record: Dictionary = records[i]
		if city.construction.get_project(int(record["project"])) == null or city.get_household_by_id(int(record["household"])) == null:
			continue
		records.remove_at(i)
		return {"a": int(record["household"]), "b": -1, "tile": record["tile"], "size": record["size"], "home": record["home"], "type": record["type"], "project": record["project"], "had_stake": record["had_stake"]}
	return {}

# The last to be given poor ground, and a family that had the ground it wanted.
static func find_poorer(city: City) -> Dictionary:
	var records: Array = city.founding.get("grounds", [])
	for i in range(records.size() - 1, -1, -1):
		var record: Dictionary = records[i]
		var household: Household = city.get_household_by_id(int(record["household"]))
		if city.construction.day - int(record["day"]) > EconomyBalance.GROUND_QUARREL_NEWS or household == null:
			break
		var envied: Household = find_envied(city, household, records) if not record.has("winner") else city.get_household_by_id(int(record["winner"]))
		if envied == null:
			continue
		records.remove_at(i)
		var quarrel: Dictionary = {"a": household.id, "b": envied.id, "tile": record["tile"], "size": record.get("size", Vector2i.ONE), "home": record["home"], "why": record["why"], "given": record.has("winner"), "project": int(record.get("project", -1)), "type": str(record.get("type", "house"))}
		var theirs: Rect2i = get_ground_of(city, envied, record["home"])
		if theirs.has_area():
			quarrel["other"] = theirs
		return quarrel
	return {}

# Where a family lives or works, or is building to.
static func get_ground_of(city: City, household: Household, is_home: bool) -> Rect2i:
	for project: ConstructionProject in city.construction.projects:
		if project.claimant_household_id == household.id and project.is_home() == is_home:
			return Rect2i(project.tile, project.size)
	var at: int = household.residence_building_id
	var stands: Building = FamilyInitiative.get_holding(city, household) if not is_home else city.buildings[at] if at >= 0 and at < city.buildings.size() else null
	return Rect2i() if stands == null else Rect2i(stands.tile, stands.size)

static func find_envied(city: City, household: Household, records: Array) -> Household:
	var best: Household = null
	for id: int in city.founding.get("suited", []):
		var other: Household = city.get_household_by_id(id)
		if other == null or other == household or HouseholdMemory.is_kin(household, other) or records.any(func(record: Dictionary) -> bool: return int(record["household"]) == id):
			continue
		if best == null or HouseholdMemory.get_disposition(household, other.id) < HouseholdMemory.get_disposition(household, best.id):
			best = other
	return best

# FamilyDevelopment.claim_plot, where the families plan: `household` is about to mark `tile`. True when another wants the same
# ground and needs it more, and the two now wait on the player.
static func contest_home(city: City, household: Household, home_type: String, tile: Vector2i) -> bool:
	if is_waiting(city, household):
		return true
	if WhoPlans.is_planned(city) or not can_open(city):
		return false
	if contest_mark(city, household, home_type):
		return true
	for other: Household in city.households:
		if other.id == household.id or other.housing_status == Household.RESIDENCE_HOUSED or city.construction.get_home_project_for(other.id) != null or GroundMarks.is_waiting(city, other, true) or HouseholdMemory.is_kin(household, other) or other.total_population <= household.total_population:
			continue
		if HomeSites.choose(city, other, FamilyDevelopment.choose_home_type(city, other))["tile"] != tile:
			continue
		# Two who would part friends settle it between them, unseen: a question whose answer is plain isn't one.
		if get_peace(city, {"a": household.id, "b": other.id}) >= PEACEFUL:
			continue
		var size: Vector2i = city.construction.get_size(home_type)
		city.construction.set_occupied(TownLogistics.footprint(tile, size), true)
		city.logistics.mark_layout_changed()
		open(city, SPOT, {"a": household.id, "b": other.id, "tile": tile, "size": size, "home": true})
		return true
	return false

# `household` would have chosen ground another has marked and not built on yet (GroundMarks), and needs it more. Not once the
# player has lent a hand there or sent the family there: that is settled.
static func contest_mark(city: City, household: Household, home_type: String) -> bool:
	for mark: Dictionary in GroundMarks.get_marks(city):
		var first: Household = city.get_household_by_id(int(mark["household"]))
		if not mark["home"] or not mark["itself"] or mark["helped"] or mark["moved"] != "" or first == null or first == household or HouseholdMemory.is_kin(household, first) or household.total_population <= first.total_population:
			continue
		if get_peace(city, {"a": first.id, "b": household.id}) >= PEACEFUL:
			continue
		GroundMarks.hold(city, mark, false)
		var wants: bool = HomeSites.choose(city, household, home_type)["tile"] == mark["tile"]
		GroundMarks.hold(city, mark, true)
		if wants:
			GroundMarks.get_marks(city).erase(mark)
			open(city, SPOT, {"a": first.id, "b": household.id, "tile": mark["tile"], "size": mark["size"], "home": true})
			return true
	return false

# One of the two waiting on a word about a home's spot.
static func is_waiting(city: City, household: Household) -> bool:
	var quarrel: Dictionary = get_open(city)
	return not quarrel.is_empty() and quarrel["kind"] == SPOT and [int(quarrel["a"]), int(quarrel["b"])].has(household.id)

# TownCommissions.site, where the families plan: the work would stand on `tile`. True while it waits on the player.
static func contest_work(city: City, record: Dictionary, tile: Vector2i) -> bool:
	var quarrel: Dictionary = get_open(city)
	if not quarrel.is_empty() and quarrel["kind"] == GIVER and int(quarrel["commission"]) == int(record["id"]):
		return true
	if record.has("spot") or WhoPlans.is_planned(city) or not can_open(city):
		return false
	var size: Vector2i = city.construction.get_size(str(record["work"]))
	var holder: Household = find_holder(city, tile, size)
	if holder == null:
		return false
	open(city, GIVER, {"a": holder.id, "b": -1, "tile": tile, "size": size, "commission": int(record["id"]), "work": str(record["work"])})
	return true

# The family that minds most whose home or workplace the ground touches, null when no one would.
static func find_holder(city: City, tile: Vector2i, size: Vector2i) -> Household:
	var near: Rect2i = Rect2i(tile, size).grow(1)
	var best: Household = null
	var most: int = 0
	for household: Household in city.households:
		var holdings: Array = [FamilyInitiative.get_holding(city, household)]
		if household.residence_building_id >= 0 and household.residence_building_id < city.buildings.size():
			holdings.append(city.buildings[household.residence_building_id])
		if not holdings.any(func(b: Building) -> bool: return b != null and near.intersects(Rect2i(b.tile, b.size))):
			continue
		var minds: int = HouseholdCharacter.get_strength(household, "private_holdings") + HouseholdCharacter.get_strength(household, "self_governing") - HouseholdCharacter.get_strength(household, "communal_labor")
		if minds > most:
			best = household
			most = minds
	return best

static func get_commission(city: City, quarrel: Dictionary) -> Dictionary:
	for record: Dictionary in city.commissions:
		if int(record["id"]) == int(quarrel["commission"]) and record["state"] == TownCommissions.WAITING:
			return record
	return {}

# --- What the families make of the past ---------------------------------------------------------------------------

# Days less that any family waits for an answer about its ground.
static func get_haste(city: City) -> int:
	return int(city.founding.get("loose", 0))

static func was_told(city: City, household: Household) -> bool:
	return (city.founding.get("told", []) as Array).has(household.id)

# Whether the family was promised its own choice, which it takes now.
static func take_promise(city: City, household: Household) -> bool:
	var promised: Array = city.founding.get("promised", [])
	if not promised.has(household.id):
		return false
	promised.erase(household.id)
	HouseholdMemory.remember(city, household, "promise_kept", "We were promised our choice of ground, and had it", null, 1.0, [] as Array[String])
	city.social.adjust_trust(household, EconomyBalance.GROUND_TRUST, "a promise kept")
	return true

static func note_bad_ground(city: City, a: Household, b: Household, over: String) -> void:
	HouseholdMemory.touch_tie(city, a, b, -2, "The quarrel over %s" % over, 0, "the quarrel over %s" % over)
	HouseholdMemory.touch_tie(city, b, a, -1, "The quarrel over %s" % over)
	var lines: Array = [city.get_lineage_origin_id(a), city.get_lineage_origin_id(b)]
	if lines[0] != lines[1]:
		(city.founding.get_or_add("bad_ground", []) as Array).append({"a": lines[0], "b": lines[1], "over": over})

# What two lines hold against each other from their founders' ground, "" for nothing (GreatQuarrels.weigh).
static func get_bad_ground(city: City, first: int, second: int) -> String:
	for one: Dictionary in city.founding.get("bad_ground", []):
		if [int(one["a"]), int(one["b"])] == [first, second] or [int(one["a"]), int(one["b"])] == [second, first]:
			return one["over"]
	return ""

# --- The answers --------------------------------------------------------------------------------------------------

static func get_answers(city: City) -> Array[String]:
	var quarrel: Dictionary = get_open(city)
	var answers: Array[String] = []
	for how: String in ANSWERS[quarrel["kind"]]:
		if can_answer(city, quarrel, how):
			answers.append(how)
	return answers

static func can_answer(city: City, quarrel: Dictionary, how: String) -> bool:
	match how:
		# A thing that stands can't be taken down.
		"down":
			return city.construction.get_project(int(quarrel["project"])) != null
		"good":
			return can_pay(city)
		# While the walls go up it can start again elsewhere, unless its own spot is what another was given. After that, a promise.
		"move", "promise":
			return (how == "move") == (not quarrel["given"] and city.construction.get_project(int(quarrel["project"])) != null)
	return true

# Whether the common store holds the food that makes ground good.
static func can_pay(city: City) -> bool:
	return TownLedger.get_community(city, "food") >= EconomyBalance.GROUND_FOOD

# How far a family holds with an answer, by what it believes.
static func get_side(household: Household, how: String) -> int:
	var add: Callable = func(sum: int, value: String) -> int: return sum + HouseholdCharacter.get_strength(household, value)
	var against: Array = HELD_FOR[HELD_AGAINST[how]] if HELD_AGAINST.has(how) else []
	return signi(int(HELD_FOR[how].reduce(add, 0)) - int(against.reduce(add, 0)))

# Those not in the quarrel who hold with it, and those who mind: [for, against].
static func count_sides(city: City, how: String) -> Array[int]:
	var quarrel: Dictionary = get_open(city)
	var sides: Array[int] = [0, 0]
	for household: Household in city.households:
		var side: int = 0 if [int(quarrel["a"]), int(quarrel["b"])].has(household.id) else get_side(household, how)
		if side != 0:
			sides[0 if side > 0 else 1] += 1
	return sides

# Left to themselves, whether the two part as friends: what lies between them, and how hard each is.
static func ends_well(city: City, quarrel: Dictionary) -> bool:
	return get_peace(city, quarrel) + FamilyInitiative.get_noise(city, city.get_household_by_id(int(quarrel["b"])), "ground:%d" % int(quarrel["a"])) > 0.0

static func get_peace(city: City, quarrel: Dictionary) -> float:
	var peace: float = 0.0
	for pair: Array in [["a", "b"], ["b", "a"]]:
		var household: Household = city.get_household_by_id(int(quarrel[pair[0]]))
		peace += float(HouseholdMemory.get_disposition(household, int(quarrel[pair[1]]))) + 0.5 * float(HouseholdCharacter.get_axis(household, HouseholdCharacter.EMPATHY) - HouseholdCharacter.get_axis(household, HouseholdCharacter.ASSERTIVENESS))
		peace += 0.5 * float(HouseholdCharacter.get_strength(household, "peaceable") + HouseholdCharacter.get_strength(household, "negotiation"))
	return peace

static func answer(city: City, how: String, by_silence: bool = false) -> void:
	var quarrel: Dictionary = get_open(city)
	if quarrel.is_empty():
		return
	# One of the two may have left since the day's look.
	if not is_live(city, quarrel):
		drop(city)
		return
	if not (ANSWERS[quarrel["kind"]] as Array).has(how) or not can_answer(city, quarrel, how):
		return
	for household: Household in city.households:
		if not [int(quarrel["a"]), int(quarrel["b"])].has(household.id):
			var side: int = get_side(household, how)
			if side != 0:
				city.social.adjust_trust(household, EconomyBalance.GROUND_TRUST_OTHERS * side, "how a quarrel over ground was settled")
	var a: Household = city.get_household_by_id(int(quarrel["a"]))
	var b: Household = city.get_household_by_id(int(quarrel["b"]))
	drop(city)
	# Written down first: the loser looks for other ground at once, and that is no new quarrel.
	(city.founding.get_or_add("settled", []) as Array).append({"kind": quarrel["kind"], "how": how, "day": city.construction.day, "silent": by_silence})
	var said: String = settle(city, quarrel, how, a, b)
	WhoPlans.move(city, EconomyBalance.PLAN_WAY_QUARREL * float(WAYS[how]))
	city.founding["news"] = {"day": city.construction.day, "text": said}
	city.settlement.record("ground_%d" % city.construction.day, said)

# What the answer does. Returns what is told of it.
static func settle(city: City, quarrel: Dictionary, how: String, a: Household, b: Household) -> String:
	var name: String = city.get_household_label(a.id)
	var other: String = city.get_household_label(b.id) if b != null else ""
	var social: TownSocial = city.social
	match how:
		"stand":
			city.founding["loose"] = get_haste(city) + 1
			return "%s built without leave, and it was let stand" % name
		"down":
			var project: ConstructionProject = city.construction.get_project(int(quarrel["project"]))
			var delivered: Dictionary = project.materials_delivered.duplicate()
			city.construction.cancel(project.id)
			for good: String in delivered:
				if int(delivered[good]) / 2 > 0:
					TownLedger.lose(city, good, int(delivered[good]) / 2, "pulled down")
			(city.founding.get_or_add("told", []) as Array).append(a.id)
			social.adjust_trust(a, -EconomyBalance.GROUND_TRUST_HARD, "its walls pulled down")
			HouseholdMemory.remember(city, a, "pulled_down", "What we built was pulled down on the leaders' word", null, 2.0, [] as Array[String])
			return "What %s built without leave was pulled down" % name
		"pay":
			(city.founding.get_or_add("owed", {}) as Dictionary)[a.id] = EconomyBalance.GROUND_FOOD
			collect(city)
			(city.founding.get_or_add("told", []) as Array).append(a.id)
			social.adjust_trust(a, -EconomyBalance.GROUND_TRUST, "paid for building without leave")
			return "%s built without leave, and owes the common store for it" % name
		"good":
			give_food(city, a)
			social.adjust_trust(a, EconomyBalance.GROUND_TRUST, "its poor ground made good")
			return "%s got poor ground, and the common store made it good" % name
		"move":
			# A home it was building for a grown child is still the child's.
			var for_itself: bool = city.construction.get_project(int(quarrel["project"])).claimant_household_id == a.id
			city.construction.cancel(int(quarrel["project"]))
			(city.founding.get_or_add("promised", []) as Array).append(a.id)
			if quarrel["home"]:
				FamilyDevelopment.claim_plot(city, a, for_itself)
			return "%s got poor ground, and you let it start again where it liked" % name
		"promise":
			(city.founding.get_or_add("promised", []) as Array).append(a.id)
			return "%s got poor ground, and was promised its own choice next time" % name
		"plan":
			social.adjust_trust(a, -EconomyBalance.GROUND_TRUST_HARD, "told that the plan stands")
			if b != null:
				note_bad_ground(city, a, b, "who got the good ground")
			return "%s got poor ground, and was told that the plan stands" % name
		"first", "need":
			var winner: Household = a if how == "first" else b
			var loser: Household = b if how == "first" else a
			social.adjust_trust(loser, -EconomyBalance.GROUND_TRUST_HARD, "its ground given to another")
			social.adjust_trust(winner, EconomyBalance.GROUND_TRUST, "given the ground it wanted")
			HouseholdMemory.touch_tie(city, loser, winner, -1, "was given the ground we wanted")
			build(city, winner, loser, quarrel["tile"])
			return "%s and %s wanted one spot, and it went to %s" % [name, other, "the first there" if how == "first" else "the greater need"]
		"leave":
			var peaceful: bool = ends_well(city, quarrel)
			# In peace the larger family gets it. Otherwise whoever pushes harder does.
			var stays: Household = b if peaceful or HouseholdCharacter.get_axis(b, HouseholdCharacter.ASSERTIVENESS) > HouseholdCharacter.get_axis(a, HouseholdCharacter.ASSERTIVENESS) else a
			var goes: Household = a if stays == b else b
			build(city, stays, goes, quarrel["tile"])
			if peaceful:
				HouseholdMemory.touch_tie(city, stays, goes, 2, "made room for us")
				HouseholdMemory.touch_tie(city, goes, stays, 1, "we made room for them")
				social.adjust_standing(goes, 0.5)
				return "%s and %s wanted one spot, and settled it between them" % [name, other]
			note_bad_ground(city, goes, stays, "the ground by the first homes")
			return "%s and %s wanted one spot, and fell out over it" % [name, other]
		"take":
			get_commission(city, quarrel)["spot"] = quarrel["tile"]
			var paid: bool = can_pay(city)
			if paid:
				give_food(city, a)
			social.adjust_trust(a, -EconomyBalance.GROUND_TRUST_HARD * (1.0 if paid else 2.0), "its ground taken for the town")
			HouseholdMemory.remember(city, a, "ground_taken", "The town took the ground at our door", null, 2.0, [] as Array[String])
			return "The town took ground at %s's door, and paid %s" % [name, "for it" if paid else "nothing for it"]
		"ask":
			var record: Dictionary = get_commission(city, quarrel)
			record["avoid"] = Rect2i(quarrel["tile"], quarrel["size"]).grow(EconomyBalance.GROUND_GIVER_TILES)
			record["wait_until"] = city.construction.day + EconomyBalance.GROUND_GIVER_DAYS
			return "The town left %s its ground, and asked who would give some" % name
	# "without"
	TownCommissions.withdraw(city, int(quarrel["commission"]))
	return "The town went without its %s sooner than take %s's ground" % [BuildingTiers.get_display_name(quarrel["work"]).to_lower(), name]

# The ground was found, and `giver` is thanked for it before everyone (TownCommissions.site).
static func honour_giver(city: City, giver: Household, work: String) -> Household:
	city.social.adjust_standing(giver, 1.0)
	HouseholdMemory.remember(city, giver, "gave_ground", "We gave the ground for the town's %s" % BuildingTiers.get_display_name(work).to_lower(), null, 1.0, [] as Array[String])
	return giver

static func give_food(city: City, household: Household) -> void:
	TownLedger.set_share(household, "food", TownLedger.get_share(household, "food") + EconomyBalance.GROUND_FOOD)

# The one builds there, the other looks elsewhere at once.
static func build(city: City, winner: Household, loser: Household, tile: Vector2i) -> void:
	FamilyDevelopment.build_home(city, winner, FamilyDevelopment.choose_home_type(city, winner), tile, true)
	WhoPlans.note_site(city, false)
	FamilyDevelopment.claim_plot(city, loser, true, false)

static func act(city: City, option: Dictionary) -> void:
	answer(city, str(option["do"]))

# The answer someone of these beliefs gives (TownRule), "" when nothing is open.
static func choose(city: City, beliefs: Dictionary) -> String:
	if get_open(city).is_empty():
		return ""
	var best: String = ""
	var most: float = -INF
	for how: String in get_answers(city):
		var score: float = 0.0
		for value: String in HELD_FOR[how]:
			score += float(beliefs.get(value, 0.0))
		if HELD_AGAINST.has(how):
			for value: String in HELD_FOR[HELD_AGAINST[how]]:
				score -= 0.5 * float(beliefs.get(value, 0.0))
		if score > most:
			most = score
			best = how
	return best

# --- For the player -----------------------------------------------------------------------------------------------

const LABELS: Dictionary = {"stand": "Let it stand", "down": "Have it taken down", "pay": "Let it stay, for %d food owed", "good": "Make it good: %d food", "move": "Let them start again", "promise": "Promise them the next choice",
	"plan": "The plan stands", "first": "First come", "need": "Greater need", "leave": "Leave it to them", "take": "Take it, and pay %d food", "ask": "Ask for a giver", "without": "Do without"}

static func get_cards(city: City) -> Array:
	var quarrel: Dictionary = get_open(city)
	if not is_on(city):
		return []
	if quarrel.is_empty():
		var news: Dictionary = city.founding.get("news", {})
		if news.is_empty() or city.construction.day - int(news["day"]) > EconomyBalance.GROUND_QUARREL_NEWS / 2:
			return []
		return [{"title": "The quarrel over ground", "lines": [news["text"] + "."], "buttons": []}]
	var a: Household = city.get_household_by_id(int(quarrel["a"]))
	var b: Household = city.get_household_by_id(int(quarrel["b"]))
	if not is_live(city, quarrel):
		return []
	var buttons: Array = get_answers(city).map(func(how: String) -> Dictionary:
		var text: String = LABELS[how] if how != "take" or can_pay(city) else "Take it, unpaid"
		return {"text": text % EconomyBalance.GROUND_FOOD if text.contains("%d") else text, "detail": describe_price(city, quarrel, how, a, b), "action": {"action": ACTION, "do": how}})
	return [{"title": get_title(city, quarrel, a), "lines": get_lines(city, quarrel, a, b), "buttons": buttons, "household": a.id, "tile": quarrel["tile"],
		"muted": ["No answer in %d day%s: %s." % [get_days_left(city), "" if get_days_left(city) == 1 else "s", (LABELS[SILENCE[quarrel["kind"]]] as String).to_lower()]]}]

static func get_title(city: City, quarrel: Dictionary, a: Household) -> String:
	var name: String = city.get_household_label(a.id)
	match quarrel["kind"]:
		UNASKED:
			return "%s built without leave" % name
		POORER:
			return "%s got the poorer ground" % name
		SPOT:
			return "Two families want one spot"
	return "A %s at %s's door" % [BuildingTiers.get_display_name(quarrel["work"]).to_lower(), name]

static func get_lines(city: City, quarrel: Dictionary, a: Household, b: Household) -> Array:
	var name: String = city.get_household_label(a.id)
	var lines: Array = []
	match quarrel["kind"]:
		UNASKED:
			lines.append("\"We waited, and no one answered. A family sees to itself.\"" if not quarrel["had_stake"] else "\"The ground you gave us was no good. A family sees to itself.\"")
		POORER:
			if quarrel["given"]:
				lines.append("You gave the spot they asked for to %s." % city.get_household_label(b.id))
			else:
				lines.append("The place you staked for their %s is %s. %s got good ground." % [name_thing(quarrel), quarrel["why"] if str(quarrel["why"]) != "" else "not what they would have chosen", city.get_household_label(b.id)])
		SPOT:
			lines.append("%s marked it first, for %d. %s has %d to house." % [name, a.total_population, city.get_household_label(b.id), b.total_population])
		GIVER:
			lines.append("It is the best ground for it, and %s would rather keep people off." % name)
	lines.append("Your word leans the town toward a plan; letting them choose leans it away.")
	return lines

# "field", for "their field".
static func name_thing(quarrel: Dictionary) -> String:
	return FoundingStakes.name_kind(FoundingStakes.HOME if quarrel["home"] else BuildingTiers.get_base_type(quarrel["type"])).trim_prefix("a ").trim_prefix("an ")

static func describe_price(city: City, quarrel: Dictionary, how: String, a: Household, b: Household) -> String:
	var name: String = city.get_household_label(a.id)
	var price: String = ""
	match how:
		"stand":
			price = "Everyone waits a day less for you."
		"down":
			price = "Half the timber is lost. They won't forget it."
		"pay":
			price = "Paid when they can. They ask next time."
		"good":
			price = "From the common store."
		"move":
			price = "Where they like. The work so far is lost."
		"promise":
			price = "They build next where they like, unasked."
		"plan":
			price = "They resent you, and %s." % city.get_household_label(b.id)
		"first":
			price = "%s trusts you less." % city.get_household_label(b.id)
		"need":
			price = "%s trusts you less." % name
		"leave":
			var peace: float = get_peace(city, quarrel)
			price = "They will likely share it out in peace." if peace >= PEACEFUL else "They will likely fall out for good." if peace <= -PEACEFUL else "It could end either way."
		"take":
			price = "%s trusts you %s." % [name, "less" if can_pay(city) else "much less: the store has nothing to pay with"]
		"ask":
			price = "%d days longer, on worse ground." % EconomyBalance.GROUND_GIVER_DAYS
		"without":
			price = "The work is given up."
	var sides: Array[int] = count_sides(city, how)
	if sides[0] + sides[1] > 0:
		price += " %s" % (", ".join([["%d agree%s" % [sides[0], "s" if sides[0] == 1 else ""], sides[0]], ["%d mind%s" % [sides[1], "s" if sides[1] == 1 else ""], sides[1]]].filter(func(each: Array) -> bool: return int(each[1]) > 0).map(func(each: Array) -> String: return each[0])) + ".")
	return price
