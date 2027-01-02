class_name FirstEvening
extends RefCounted

# What is said the evening before a player's first town begins (docs/TOWN_UI.md, The evening before): a game about how
# this one differs from others of its kind. The player tries what every town builder teaches, sending someone to work,
# and is politely refused; then finds the levers that do move people, and what each costs.
#
# Nothing here changes the town. Every answer is read from the rules the town then lives by: a family's calling
# (CultureEffects), its view of a priority (CommunityPriority), and what it gives, sells or hides when the common store
# calls on it (CommonCall). tests/first_evening_validation.gd holds the two together.

const SCENES: Array[String] = ["send", "lead", "winter", "yours"]
const MOST_FACES: int = 6

# The winter supposed in the third scene: what each family has stacked, and what of it is its own winter's keep.
const HEAP: int = 60
const KEEP: int = 20

const GOOD: String = "good"
const POOR: String = "poor"
const PLAIN: String = ""

const TITLES: Dictionary = {
	"send": "Put someone to work",
	"lead": "Then say what matters",
	"winter": "Now suppose it is January",
	"yours": "Where you make the difference",
}
const WORKS: Dictionary = {
	Building.BUILDING_FARM: {"text": "Work a field", "icon": "field", "poor": "Put me in a field and you'll get three sacks where a farmer fills four."},
	Building.BUILDING_WOODCUTTER: {"text": "Cut wood", "icon": "axe", "poor": "Give me an axe and you'll get three logs where a woodsman brings four."},
	Building.BUILDING_TOOLMAKER: {"text": "Make tools", "icon": "hammer", "poor": "Put me at a bench and you'll get three hoes where a smith makes four."},
}
const CALLED: Dictionary = {
	"soil": "People of the soil", "forest": "People of the forest", "stone": "Stone people", "deep_earth": "People of the deep earth",
	"forge_bench": "Forge and bench people", "loom": "People of the loom", "road": "People of the road", "water": "People of the water",
	"shield": "People of the shield", "hearth": "People of the hearth", "word": "People of the word", "muse": "People of the muse",
}
const GLAD: Array[String] = [
	"%s, that's us. I was going to try for that anyway. Nobody had to send me.",
	"%s, as far back as anyone remembers. You'd have found me at it whether you asked or not.",
]
const UNFIT: Array[String] = ["%s, that's us. %s", "I could. I'd be bad at it, and we'd both know whose idea it was. %s, you see. %s"]
const UNSURE: Array[String] = [
	"Perhaps. I'd want to see what the town is short of first, and what the neighbours take up.",
	"It's honest work. So are the other two. I'll choose when I've slept on it.",
	"Ask me what I think of it and I'll tell you. Send me, and I'll still be sitting here.",
]
const LEADS: Dictionary = {
	CommunityPriority.FOOD: {"text": "Food", "icon": "wheat"},
	CommunityPriority.HOUSING: {"text": "Homes", "icon": "house"},
	CommunityPriority.INVESTMENT: {"text": "Better workshops", "icon": "hammer"},
	CommunityPriority.COOPERATION: {"text": "Helping each other", "icon": "meeting"},
}
const HOWS: Dictionary = {
	CommonCall.ASK: {"text": "Ask them for it", "icon": "meeting"},
	CommonCall.BUY: {"text": "Buy it from them", "icon": "scales"},
	CommonCall.LEVY: {"text": "Take a share", "icon": "bell"},
}
# What the player decides, and the page it is on (SidebarPurpose names the same split page by page).
const YOURS: Array[Dictionary] = [
	{"icon": "scroll", "title": "What this town is for", "text": "Two or three promises, sworn before summer. The families judge you by them every year.", "page": "The charter"},
	{"icon": "field", "title": "Which land is opened", "text": "Families choose their own spot on the land you open. You also ask for what the town builds together.", "page": "Planning"},
	{"icon": "meeting", "title": "What comes first, and what is shared", "text": "What you ask for, how much each family puts in the common store, who stands watch.", "page": "Community"},
	{"icon": "scales", "title": "What is bought and sold", "text": "Which traders' offers to take. A thing that sells well is a thing somebody may start making.", "page": "Trade"},
	{"icon": "family", "title": "Who gets help", "text": "You can read every family's reasons. Give one firewood, and the others will have opinions.", "page": "Families"},
]
# Where the player plans the town, the ground is theirs too.
const YOURS_PLANNED: Dictionary = {"icon": "field", "title": "Where homes and work go", "text": "You mark the ground, under the map. A family with no mark to suit it asks you where.", "page": "The map"}

const YOURS_BUILT: Dictionary = {"icon": "field", "title": "What is built, and where", "text": "You place workshops and houses, under the map, from the common store. Families choose which to take on.", "page": "The map"}

static func get_yours(city: City) -> Array[Dictionary]:
	if not WhoPlans.is_planned(city):
		return YOURS
	var lines: Array[Dictionary] = YOURS.duplicate()
	lines[1] = YOURS_BUILT if WhoPlans.is_built(city) else YOURS_PLANNED
	return lines

const THEIRS: Array[String] = ["choose their work", "build their homes and workshops", "marry, and raise children", "help a neighbour, or fall out with one", "stay, or pack up and leave"]

static func is_ready(city: City) -> bool:
	return city != null and city.influence.enabled and not city.households.is_empty()

static func get_faces(city: City) -> Array[Household]:
	return city.households.slice(0, MOST_FACES)

static func get_intro(city: City, scene: String) -> String:
	match scene:
		"send":
			return ("Tomorrow %s begins." if city.construction.day <= 1 else "Think back to the evening before %s began.") % city.name + " You have built towns before, so you know the first move: choose a job, choose someone, and send them to it. Go on."
		"lead":
			return "You can't send them. You can say what the town should put first, and let each of them make up their own mind about it. Try a few."
		"winter":
			return "The common store has no wood left for the homes it warms. Every family has %d logs stacked by its own door and needs %d of them. The rest is spare, and it is theirs. What do you do?" % [HEAP, KEEP]
	return "They live here. You lead them. Other games ask how fast you can build a town; here the question is who will still want to live in it."

# --- Sending someone to work -------------------------------------------------------------------------

# {"label", "text", "tone"}: how a founder takes being sent.
static func answer_sending(household: Household, work: String) -> Dictionary:
	var fit: String = CultureEffects.get_calling_match(household.values, work)
	var callings: Array = CultureEffects.get_callings(household.values)
	if fit == CultureEffects.MATCH_GOOD:
		# The calling that draws them to it, not merely their first.
		var drawn: Array = CultureEffects.BUILDING_CALLINGS[work]
		var own: Array = callings.filter(func(calling: String) -> bool: return drawn.has(calling))
		return {"label": "Going anyway", "text": GLAD[household.id % GLAD.size()] % CALLED[own[0]], "tone": GOOD}
	if fit == CultureEffects.MATCH_POOR:
		return {"label": "Not cut out for it", "text": UNFIT[household.id % UNFIT.size()] % [CALLED[callings[0]], WORKS[work]["poor"]], "tone": POOR}
	return {"label": "Will think about it", "text": UNSURE[household.id % UNSURE.size()], "tone": PLAIN}

# Where the player plans the town there is ground to mark, and still no one to send.
const AFTER_SENDING_PLANNED: String = "Nobody moved. There are no workers to place here. You mark the ground, as you said you would; each family still picks its own work and builds with its own hands, by what it believes, what it is good at and what the town is short of."
const AFTER_SENDING_BUILT: String = "Nobody moved. There are no workers to place here. You build the workshops and houses, from the common store; each family still picks its own work, by what it believes, what it is good at and what the town is short of, and may leave what you built standing empty."
const AFTER_SENDING: String = "Nobody moved. There are no workers to place here, and no buildings to put down. Each family picks its own work and builds its own home, by what it believes, what it is good at and what the town is short of."

# --- Saying what comes first --------------------------------------------------------------------------

# A founder's own words for the reasons CommunityPriority gives; a reason not here is shown as it is written there.
const IN_WORDS: Dictionary = {
	"it still has no proper home": "\"We're sleeping in a tent.\"", "it wants a better home": "\"We want a better home.\"", "it has its own home": "\"We have ours.\"", "its kin have no proper home": "\"My kin have no roof.\"",
	"the town's food is short": "\"We're short of food.\"", "the stores hold half a year of food": "\"There's plenty.\"", "it puts food first": "\"Bread first. Then we'll see.\"", "it is getting by on little": "\"We've little enough.\"",
	"it works by hand": "\"I'm sick of doing it by hand.\"", "its own work is already improved": "\"I've a good shop already.\"", "it wants to get on": "\"I mean to get on.\"", "it would spend scarce wood and tools": "\"With what wood? What tools?\"",
	"the family is cautious": "\"Let's not gamble yet.\"", "the family is very cautious": "\"Let's not gamble at all.\"", "the family is daring": "\"I'd take the chance.\"", "the family is very daring": "\"What are we waiting for?\"",
	"it values working together": "\"Many hands. Always.\"", "it believes neighbours should help one another": "\"Neighbours help. That's all.\"", "it prefers to work alone": "\"I work better alone.\"", "it puts its own holding first": "\"My own place comes first.\"", "its kin need help": "\"My kin need it.\"",
	"it holds that families should decide their own work": "\"That's for us to decide.\"", "it follows the gathering's lead": "\"If that's what you think.\"", "it trusts the gathering": "\"I trust you on it.\"", "it distrusts the gathering": "\"I don't trust you on it.\"",
}

# {"label", "text", "tone"}: one family's view, as the Community page would give it.
static func get_view(city: City, household: Household, priority: String) -> Dictionary:
	var view: Dictionary = CommunityPriority.get_view(city, household, priority)
	var score: float = float(view["score"])
	var reasons: Array[String] = FamilyInitiative.get_reasons(view["terms"], score > 0.0, 1)
	var label: String = {CommunityPriority.SUPPORTS: "For it", CommunityPriority.OPPOSES: "Against it"}.get(view["stance"], "Doesn't much mind")
	return {"label": label, "text": IN_WORDS.get(reasons[0], UiKit.capital(reasons[0]) + ".") if not reasons.is_empty() else "", "tone": {CommunityPriority.SUPPORTS: GOOD, CommunityPriority.OPPOSES: POOR}.get(view["stance"], PLAIN)}

static func describe_views(city: City, priority: String) -> String:
	var tones: Array = get_faces(city).map(func(household: Household) -> String: return get_view(city, household, priority)["tone"])
	var fors: int = tones.count(GOOD)
	var against: int = tones.count(POOR)
	var count: String = "%s for it, %s against." % [UiKit.capital(name_count(fors)), name_count(against)]
	return count + " Whatever you choose, each of them still decides. It leans on what they do next, and most on those who trust you. Keep changing your mind and they will trust you less."

static func name_count(count: int) -> String:
	return ["nobody", "one", "two", "three", "four", "five", "six"][count] if count <= 6 else str(count)

# --- The hungry store ----------------------------------------------------------------------------------

# What one family would do with HEAP logs, by the common store's own rules: {"units", "hides", "label", "text", "tone"}.
static func get_outcome(city: City, household: Household, how: String, heap: int = HEAP, keep: int = KEEP) -> Dictionary:
	var spare: int = heap - keep
	match how:
		CommonCall.ASK:
			var given: int = int(floor(float(spare) * CommonCall.get_giving(city, household)))
			var lean: float = TownCompact.get_giving_lean(household)
			return {"units": given, "hides": 0, "label": "Gives %d" % given if given > 0 else "Gives nothing", "text": "Believes in sharing." if lean > 0.0 else "Holds that what's theirs is theirs." if lean < 0.0 else "", "tone": GOOD if given > 0 else POOR}
		CommonCall.BUY:
			var sold: int = int(floor(float(spare) * EconomyBalance.CALL_BUY_PART)) if household.trust > -2 else 0
			return {"units": sold, "hides": 0, "label": "Sells %d" % sold if sold > 0 else "Won't sell", "text": "Pleased to be paid." if sold > 0 else "Doesn't trust you.", "tone": GOOD if sold > 0 else POOR}
	var due: int = int(floor((float(heap) - 0.5 * float(keep)) * EconomyBalance.CALL_LEVY_PART))
	var hides: int = int(round(float(due) * CommonCall.get_hiding(city, household)))
	var grudge: float = CommonCall.get_grudge(city, household)
	var felt: String = "Trusts you much less." if grudge > EconomyBalance.LEVY_GRUDGE * 1.2 else "Trusts you a little less." if grudge < EconomyBalance.LEVY_GRUDGE * 0.8 else "Trusts you less."
	return {"units": due - hides, "hides": hides, "label": "Loses %d" % (due - hides), "text": ("Hides %d. " % hides if hides > 0 else "") + felt, "tone": POOR}

static func count_wood(city: City, how: String) -> int:
	return get_faces(city).reduce(func(sum: int, household: Household) -> int: return sum + int(get_outcome(city, household, how)["units"]), 0)

static func describe_outcome(city: City, how: String) -> String:
	var wood: int = count_wood(city, how)
	match how:
		CommonCall.ASK:
			return "%d logs, freely given. Whoever gives most is thought better of, and whoever gives nothing is noticed. Ask again too soon and there will be less." % wood
		CommonCall.BUY:
			return "%d logs, and nobody minds. It costs the common store about %d food, and it is a long way to the harvest." % [wood, int(ceil(float(wood) * CommonCall.get_price(city, "wood")))]
	return "%d logs, quickly, whether they like it or not. They don't. Next time more of it will be hidden, and what you ask for will weigh less with them." % wood

const ALL_TRIED: String = "Three ways to the same warm hearths, and none of them is the right one. The families remember which you chose."
