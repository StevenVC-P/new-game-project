extends RefCounted

# What someone playing by pictures alone is asked, now and then, about what the game should have told them: how many live
# here, how much wood there is, how the Alder family is housed (docs/SCREEN_QUESTIONS.md). Asked by remote_play.gd.
#
# The truth is read from a save written as the question is asked, never from the panels: a page that shows a wrong figure
# must be caught by this, not agreed with. So nothing here may call scripts/ui.
#
# A question: "ask" is what is said ({town} and {family} are filled in), "form" how it is answered, and "looks" how many
# commands it should take someone who knows a little of the game: 0 is there to read on the main screen.

const NUMBER: String = "number"
const YES_NO: String = "yes or no"
const WORD: String = "word"
const NAME: String = "name"

const QUESTIONS: Array[Dictionary] = [
	{"id": "people", "looks": 0, "form": NUMBER, "ask": "How many people live in {town}?"},
	{"id": "families", "looks": 0, "form": NUMBER, "ask": "How many families live in {town}?"},
	{"id": "food_days", "looks": 0, "form": NUMBER, "ask": "For how many days will the food {town} has in store last?"},
	{"id": "season", "looks": 0, "form": WORD, "ask": "What season is it?"},
	{"id": "year", "looks": 0, "form": NUMBER, "ask": "Which year is it?"},
	{"id": "stage", "looks": 0, "form": WORD, "ask": "What kind of place is {town} by now? Use the game's own word for its size."},
	{"id": "unhoused", "looks": 0, "form": NUMBER, "ask": "How many families have no house of their own?"},
	{"id": "at_work", "looks": 0, "form": NUMBER, "ask": "How many of the town's hands are at work?"},
	{"id": "danger", "looks": 0, "form": YES_NO, "ask": "Is a band of robbers or an army known to be on its way to {town}?"},
	{"id": "trader", "looks": 0, "form": YES_NO, "ask": "Is a trader visiting {town} now?"},
	{"id": "leaving", "looks": 0, "form": NUMBER, "ask": "How many families are thinking of leaving?"},
	{"id": "food", "looks": 2, "form": NUMBER, "ask": "How much food is there in {town}?"},
	{"id": "wood", "looks": 2, "form": NUMBER, "ask": "How much wood is there in {town}?"},
	{"id": "tools", "looks": 2, "form": NUMBER, "ask": "How many tools are there in {town}?"},
	{"id": "eaten", "looks": 2, "form": NUMBER, "ask": "How much food does {town} eat in a day?"},
	{"id": "newcomers", "looks": 3, "form": YES_NO, "ask": "As things stand, could a new family come to live in {town}?"},
	{"id": "building", "looks": 4, "form": NUMBER, "ask": "How many things are being built in {town} now, counting those waiting for hands or timber?"},
	{"id": "who_leaves", "looks": 3, "form": NAME, "ask": "Name one family that is thinking of leaving."},
	{"id": "family_size", "looks": 3, "form": NUMBER, "ask": "How many people are there in the family of {family}?"},
	{"id": "family_home", "looks": 3, "form": WORD, "ask": "What does the family of {family} live in: a house, a hut, a tent, or nothing at all?"},
	{"id": "family_work", "looks": 3, "form": YES_NO, "ask": "Does the family of {family} have a workplace of its own?"},
	{"id": "family_friend", "looks": 3, "form": NAME, "ask": "Name a family that the family of {family} is close to."},
	{"id": "family_rival", "looks": 3, "form": NAME, "ask": "Name a family that the family of {family} is at odds with."},
	{"id": "family_belief", "looks": 3, "form": WORD, "ask": "Name one thing the family of {family} holds dear."},
	{"id": "family_trust", "looks": 3, "form": WORD, "ask": "What does the family of {family} think of you?"},
]

const UNKNOWN: String = "unknown"
const RIGHT: String = "right"
const WRONG: String = "wrong"

static func get_question(id: String) -> Dictionary:
	for question: Dictionary in QUESTIONS:
		if question["id"] == id:
			return question
	return {}

# --- The truth, from a save ---------------------------------------------------------------------------

# The town as the save holds it: {"city", "calendar"}.
static func read_save(state: Dictionary, town: int) -> Dictionary:
	var calendar: Calendar = Calendar.new()
	SaveCodec.restore(calendar, state["calendar"])
	return {"city": GameState.restore_city(state["cities"][town]), "calendar": calendar}

# What would be right: {"is": the truth, "within": how far off a number may be, "also": other words as good}.
# {} where the question doesn't fit the town as it stands.
static func get_truth(id: String, saved: Dictionary, family: int = -1) -> Dictionary:
	var city: City = saved["city"]
	var calendar: Calendar = saved["calendar"]
	var household: Household = city.get_household_by_id(family)
	# A grown town mostly lives in its quarters, where families are counted, not named.
	var grown: bool = TownQuarters.get_people(city) > 0
	match id:
		"people":
			return {"is": TownQuarters.get_town_people(city)}
		"families":
			return {"is": TownQuarters.get_town_families(city)}
		"food_days":
			return {"is": floori(float(TownQuarters.get_larder(city)["days"]) if grown else city.get_food_days_stored()), "within": 1}
		"season":
			return {"is": calendar.get_current_season().to_lower(), "also": ["fall"] if calendar.get_current_season() == "Autumn" else []}
		"year":
			return {"is": calendar.current_year}
		"stage":
			var title: String = city.settlement.get_title().to_lower()
			return {"is": title, "also": ["camp"] if title == "founding camp" else [title.trim_prefix("a declining ")]}
		"unhoused":
			return {} if grown else {"is": city.households.filter(func(one: Household) -> bool: return one.housing_status != Household.RESIDENCE_HOUSED).size()}
		"at_work":
			return {} if grown else {"is": int(city.resources["assigned_workers"])}
		"danger":
			return {"is": yes(city.defense.is_band_coming())}
		"trader":
			return {"is": yes(city.trade.is_trader_here())}
		"leaving":
			return {"is": HouseholdMigration.get_households_considering_departure(city).size()}
		"food":
			return {} if grown else {"is": int(city.resources["food"])}
		"wood", "tools":
			return {"is": int(city.resources[id])}
		"eaten":
			return {} if grown else {"is": int(city.resources["food_consumption_rate"])}
		"newcomers":
			# Told among the figures, which a young town's panel hasn't opened yet.
			return {"is": yes(HouseholdMigration.get_arrival_blocker(city) == "")} if GrowingMenus.is_open(city, GrowingMenus.LIFE) else {}
		"building":
			return {"is": city.construction.projects.size()}
		"who_leaves":
			var names: Array = HouseholdMigration.get_households_considering_departure(city).map(func(one: Household) -> String: return city.get_household_label(one.id))
			return {} if names.is_empty() else {"is": names[0], "also": names.slice(1)}
		"family_size":
			return {} if household == null else {"is": household.total_population}
		"family_home":
			return {} if household == null else {"is": get_home(city, household)}
		"family_work":
			return {} if household == null else {"is": yes(FamilyInitiative.get_holding(city, household) != null)}
		"family_friend", "family_rival":
			if household == null or not FamilyFavours.is_on(city):
				return {}
			var tied: Array = FamilyBonds.get_bonds(city, household).filter(func(bond: Dictionary) -> bool: return bond["good"] == (id == "family_friend")).map(func(bond: Dictionary) -> String: return city.get_household_label(int(bond["household"])))
			return {} if tied.is_empty() else {"is": tied[0], "also": tied.slice(1)}
		"family_belief":
			var dear: Array = FamilyBonds.get_ways_block(household)["items"].map(func(item: Dictionary) -> String: return str(item["text"]).to_lower()) if household != null and FamilyFavours.is_on(city) else []
			return {} if dear.is_empty() else {"is": dear[0], "also": dear.slice(1)}
		"family_trust":
			return {} if household == null or not FamilyFavours.is_on(city) else {"is": str(FamilyBonds.get_regard_block(city, household)["word"]).to_lower(), "also": [str(FamilyBonds.get_regard_block(city, household)["word"]).to_lower().trim_suffix(" you").trim_suffix(" about")]}
	return {}

static func yes(so: bool) -> String:
	return "yes" if so else "no"

static func get_home(city: City, household: Household) -> String:
	match household.housing_status:
		Household.RESIDENCE_HOUSED:
			return "hut" if city.is_household_in_rough_housing(household) else "house"
		Household.RESIDENCE_TEMPORARY:
			return "tent"
	return "nothing"

# --- Choosing what to ask -----------------------------------------------------------------------------

# One of the questions asked least so far that fits the town: {"id", "ask", "form", "looks", "family"}. {} if none does.
static func choose(saved: Dictionary, asked: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var city: City = saved["city"]
	var family: int = city.households[rng.randi_range(0, city.households.size() - 1)].id if not city.households.is_empty() else -1
	var fitting: Array = QUESTIONS.filter(func(question: Dictionary) -> bool: return not get_truth(question["id"], saved, family).is_empty())
	if fitting.is_empty():
		return {}
	var fewest: int = fitting.map(func(question: Dictionary) -> int: return int(asked.get(question["id"], 0))).min()
	fitting = fitting.filter(func(question: Dictionary) -> bool: return int(asked.get(question["id"], 0)) == fewest)
	var chosen: Dictionary = fitting[rng.randi_range(0, fitting.size() - 1)].duplicate()
	chosen["family"] = family if str(chosen["ask"]).contains("{family}") else -1
	chosen["ask"] = str(chosen["ask"]).format({"town": city.name, "family": city.get_household_label(family) if family >= 0 else ""})
	return chosen

# --- Marking ------------------------------------------------------------------------------------------

# What is wrong with the form of an answer, or "". It says nothing of whether the answer is right.
static func find_fault(form: String, said: String) -> String:
	var plain: String = tidy(said)
	if plain == "":
		return "say what you read"
	if plain == UNKNOWN:
		return ""
	match form:
		NUMBER:
			return "" if get_numbers(said).size() == 1 else "answer with one number, as in: answer 12 @ the top bar"
		YES_NO:
			return "" if plain in ["yes", "no"] else "answer yes or no, as in: answer yes @ the top bar"
	return ""

static func mark(form: String, said: String, truth: Dictionary) -> String:
	var plain: String = tidy(said)
	if plain == UNKNOWN:
		return UNKNOWN
	if truth.is_empty():
		return WRONG
	if form == NUMBER:
		var numbers: Array[float] = get_numbers(said)
		return RIGHT if numbers.size() == 1 and absf(numbers[0] - float(truth["is"])) <= float(truth.get("within", 0)) else WRONG
	for good: Variant in [truth["is"]] + (truth.get("also", []) as Array):
		if plain == tidy(str(good)):
			return RIGHT
		# Half a name will do: nobody says the whole of it.
		if form == NAME and Array(tidy(str(good)).split(" ")).has(plain):
			return RIGHT
	return WRONG

# In small letters, without stops or the little words people put round an answer.
static func tidy(said: String) -> String:
	var kept: PackedStringArray = []
	for word: String in said.to_lower().replace(",", " ").replace(".", " ").replace("\"", " ").replace("'", "").split(" ", false):
		if not word in ["a", "an", "the", "family", "of"]:
			kept.append(word)
	var plain: String = " ".join(kept)
	return "nothing" if plain in ["none", "nothing at all", "no shelter"] else plain

static func get_numbers(said: String) -> Array[float]:
	var found: Array[float] = []
	var pattern: RegEx = RegEx.create_from_string("\\d+(\\.\\d+)?")
	for each: RegExMatch in pattern.search_all(RegEx.create_from_string("(?<=\\d),(?=\\d{3})").sub(said, "", true)):
		found.append(float(each.get_string()))
	return found
