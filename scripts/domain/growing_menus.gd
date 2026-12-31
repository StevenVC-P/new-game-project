class_name GrowingMenus
extends RefCounted

# What of the town's panel a new player has yet (docs/TOWN_UI.md, Pages open as the town grows; owner, 2026-12-30: "keep it
# simple from the start and unlock menu items as the town levels or grows"). A camp of six families met five pages and
# fourteen sections on its first morning. Now each part opens when the town has grown into it or when its matter comes up,
# one at a time, and by a set day at the latest, so a town that struggles is never kept from anything.
#
# Only the panel waits. Every system runs from the first day as it always did, trouble always shows, and anything that sends
# the player to a closed part opens it. Nothing in the town reads this.
#
# City.menus: {"open": {part: day}, "seen": {part: day}, "last": day}. Empty: everything is open (an older saved game, a
# player's later towns, a test).

const LAND: String = "land"
const CHARTER: String = "charter"
const LEADING: String = "leading"
const FIGURES: String = "figures"
const WORKS: String = "works"
const SHARES: String = "shares"
const TRADE: String = "trade"
const BELIEF: String = "belief"
const WATCH: String = "watch"
const LIFE: String = "life"
const RULES: String = "rules"
const REGARD: String = "regard"
const CRAFTS: String = "crafts"
const WORKSHOPS: String = "workshops"
const MONEY: String = "money"

const NEVER: int = 99
# Days between two parts opening of themselves, so a town that grows fast isn't handed everything at once.
const DAYS_BETWEEN: int = 12
# A part's own card stands this long, or until its page is looked at.
const DAYS_NEW: int = 30
# Food is short on the first morning in every camp; the first weeks have it in the founder's first word and in the year's list.
const DAYS_FOOD_IS_LISTED: int = 20

# In the order they open. "stage": the size that opens it; "day": the latest it opens. "tab" and "to": where it is. "name" and
# "when": how it is spoken of before; "title" and "line": how it is announced (none: it only appears).
const PARTS: Array[Dictionary] = [
	{"id": LAND, "stage": SettlementStage.HAMLET, "day": 12, "tab": "planning", "to": "Open land", "name": "the land", "when": "in the second week",
		"title": "You can open land now", "line": "Families build and farm only where you allow it. The Planning page has the marks for homes, fields and clearing."},
	{"id": CHARTER, "stage": NEVER, "day": 30, "tab": "", "name": "the town's promises", "when": "in the second month"},
	{"id": LEADING, "stage": SettlementStage.HAMLET, "day": 90, "tab": "community", "to": "The town's course", "name": "the town's course", "when": "when every family has a home, or by summer",
		"title": "The town has a course to set", "line": "The Community page is where you lead: change what comes first, see who agrees, and ask for work the town lacks."},
	{"id": FIGURES, "stage": SettlementStage.HAMLET, "day": 90, "tab": "overview", "name": "", "when": ""},
	{"id": WORKS, "stage": SettlementStage.HAMLET, "day": 105, "tab": "planning", "to": "Commission a common work", "name": "common works", "when": "once this is a hamlet",
		"title": "The town can build together", "line": "Ask for a storehouse, a well or a watch post and roughly where. The families pick the spot and raise it."},
	{"id": SHARES, "stage": NEVER, "day": 90, "tab": "community", "to": "The town's course", "name": "what families share", "when": "with the summer council",
		"title": "What families give and take", "line": "You can now set how much of what each family makes goes to the common store, and how much they may draw from it."},
	{"id": TRADE, "stage": SettlementStage.VILLAGE, "day": 150, "tab": "trade", "to": "", "name": "trade", "when": "when the first trader comes",
		"title": "The town can trade", "line": "The Trade page shows what other towns want and what they would give for it."},
	{"id": BELIEF, "stage": SettlementStage.VILLAGE, "day": 180, "tab": "community", "to": "Guiding wisdom", "name": "the town's wisdom", "when": "in autumn",
		"title": "What does this town believe in?", "line": "Choose a guiding wisdom. It stays, and it shapes how families here think for years."},
	{"id": WATCH, "stage": SettlementStage.VILLAGE, "day": 360, "tab": "community", "to": "Watch and militia", "name": "the watch and the militia", "when": "when danger is near, or in the second year",
		"title": "The town can defend itself", "line": "Decide how the watch drills and whether the militia musters."},
	{"id": LIFE, "stage": SettlementStage.VILLAGE, "day": 360, "tab": "community", "to": "How the town lives", "name": "how the town lives", "when": "in the second year",
		"title": "A way of life is forming", "line": "What families work at and believe is becoming the town's own way. The Community page tells you which."},
	{"id": RULES, "stage": SettlementStage.VILLAGE, "day": 390, "tab": "community", "to": "Standing answers", "name": "standing answers", "when": "in the second year",
		"title": "Some questions can answer themselves", "line": "If families keep asking you the same thing, set a standing answer to it."},
	{"id": REGARD, "stage": SettlementStage.VILLAGE, "day": 420, "tab": "community", "to": "Regard and leadership", "name": "who the town looks up to", "when": "in the second year",
		"title": "People have begun to look up to some", "line": "See who is respected and why, and who might keep the town for you."},
	{"id": CRAFTS, "stage": SettlementStage.VILLAGE, "day": 450, "tab": "trade", "to": "The town's order", "name": "orders and masters", "when": "as a village, or in the second year",
		"title": "Orders and masters", "line": "Promise to buy a good each month so that someone takes up making it, or send abroad for a master to teach it."},
	{"id": WORKSHOPS, "stage": SettlementStage.VILLAGE, "day": 480, "tab": "community", "to": "Halls and what they're for", "name": "halls and workshops", "when": "as a village, or in the second year",
		"title": "Halls, and who owns the workshops", "line": "Give a hall a purpose, and settle whether workshops belong to families or to all."},
	{"id": MONEY, "stage": SettlementStage.VILLAGE, "day": 510, "tab": "trade", "to": "", "name": "coin", "when": "as a village, or in the second year",
		"title": "Which coin does the town use?", "line": "The Trade page shows whose money passes here and what it is worth. You can leave the choice to the families."},
]

# Which part a heading on a page is of. A heading that isn't here shows whenever its own system has something to say.
const HEADINGS: Dictionary = {
	"The charter": CHARTER,
	"The town's course": LEADING, "What the community asks": LEADING,
	"How families live": FIGURES,
	"Commission a common work": WORKS, "Shared works": WORKS,
	"Shared resources": SHARES,
	"Guiding wisdom": BELIEF,
	"Watch and militia": WATCH,
	"How the town lives": LIFE, "How far the town has come": LIFE, "Customs forming": LIFE,
	"Standing answers": RULES,
	"Regard and leadership": REGARD, "The gathering": REGARD, "Who keeps the town": REGARD,
	"The town's order": CRAFTS, "Masters and their ways": CRAFTS, "Raising goods to trade": CRAFTS,
	"Halls and what they're for": WORKSHOPS, "Who owns the workshops": WORKSHOPS,
	"Other coins": MONEY, "Foreign money": MONEY,
}

static func turn_on(city: City) -> void:
	city.menus = {"open": {}, "seen": {}, "last": 0}

# Whether parts of this town's panel still wait.
static func is_on(city: City) -> bool:
	return not city.menus.is_empty()

static func is_open(city: City, part: String) -> bool:
	return not is_on(city) or (city.menus["open"] as Dictionary).has(part)

static func get_part(id: String) -> Dictionary:
	for part: Dictionary in PARTS:
		if part["id"] == id:
			return part
	return {}

# A page is there once anything on it is. The Overview and the Families always are.
static func is_tab_open(city: City, tab: String) -> bool:
	if not is_on(city):
		return true
	var parts: Array = PARTS.filter(func(part: Dictionary) -> bool: return part["tab"] == tab and tab != "overview")
	return parts.is_empty() or parts.any(func(part: Dictionary) -> bool: return is_open(city, part["id"]))

static func open(city: City, part: String) -> void:
	if not is_open(city, part):
		city.menus["open"][part] = city.construction.day

static func open_all(city: City) -> void:
	city.menus = {}

# --- When -----------------------------------------------------------------------------------------------

# Its matter has come up: it opens at once, whatever opened yesterday.
static func has_cause(city: City, id: String) -> bool:
	match id:
		LAND:
			return city.construction.families_without_plot > 0
		SHARES:
			return TownPetitions.is_on(city) and TownPetitions.is_council_open(city)
		TRADE:
			return city.trade.is_trader_here() or not (city.nation.get("offers", []) as Array).is_empty() or not SisterTowns.get_towns(city).is_empty()
		WATCH:
			return city.defense.is_band_coming() or not city.defense.battle_reports.is_empty()
		REGARD:
			return TownSteward.is_kept(city)
	return false

static func is_due(city: City, part: Dictionary) -> bool:
	return city.settlement.stage >= int(part["stage"]) or city.construction.day >= int(part["day"])

static func advance_day(city: City) -> void:
	if not is_on(city):
		return
	var day: int = city.construction.day
	var waits: bool = false
	for part: Dictionary in PARTS:
		if is_open(city, part["id"]):
			continue
		waits = true
		if has_cause(city, part["id"]):
			open(city, part["id"])
		elif is_due(city, part) and (not part.has("title") or day - int(city.menus["last"]) >= DAYS_BETWEEN):
			open(city, part["id"])
			if part.has("title"):
				city.menus["last"] = day
	# The last of them has been open long enough to be no news.
	if not waits and get_new(city).is_empty():
		open_all(city)

# --- What the panel asks --------------------------------------------------------------------------------

# A page's blocks without the headings that wait, and what stands under them.
static func keep_open(city: City, blocks: Array) -> Array:
	if not is_on(city):
		return blocks
	var kept: Array = []
	var shown: bool = true
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "heading":
			shown = is_open(city, str(HEADINGS.get(block["text"], ""))) or not HEADINGS.has(block["text"])
		if shown:
			kept.append(block)
	return kept

# The player was sent to a page, or to a heading on it: what they were sent to is open.
static func go_to(city: City, tab: String, heading: String = "") -> void:
	if not is_on(city):
		return
	if HEADINGS.has(heading):
		open(city, HEADINGS[heading])
	if not is_tab_open(city, tab):
		for part: Dictionary in PARTS:
			if part["tab"] == tab:
				open(city, part["id"])
				break

static func note_page(city: City, tab: String) -> void:
	if is_on(city):
		for part: Dictionary in PARTS:
			if part["tab"] == tab and is_open(city, part["id"]) and not (city.menus["seen"] as Dictionary).has(part["id"]):
				city.menus["seen"][part["id"]] = city.construction.day

# The parts opened lately that the player hasn't looked at.
static func get_new(city: City) -> Array:
	if not is_on(city):
		return []
	return PARTS.filter(func(part: Dictionary) -> bool: return part.has("title") and is_open(city, part["id"]) and not (city.menus["seen"] as Dictionary).has(part["id"]) and city.construction.day - int(city.menus["open"][part["id"]]) < DAYS_NEW)

static func is_new_tab(city: City, tab: String) -> bool:
	return get_new(city).any(func(part: Dictionary) -> bool: return part["tab"] == tab)

# One thing that has just opened ({} when nothing has).
static func get_card(city: City) -> Dictionary:
	var fresh: Array = get_new(city)
	if fresh.is_empty():
		return {}
	var part: Dictionary = fresh[0]
	return {"kind": "card", "title": part["title"], "tag": "new", "lines": [part["line"]], "buttons": [{"text": "Take a look", "primary": true, "action": {"action": "show_tab", "tab": part["tab"], "to": part["to"]}}]}

# What opens next, in a line ("" when nothing waits).
static func describe_next(city: City) -> String:
	for part: Dictionary in PARTS:
		if part["name"] != "" and not is_open(city, part["id"]):
			return "Next for you to decide: %s, %s." % [part["name"], part["when"]]
	return ""

# What is still to come, folded away, and the way to have it all now ([] when nothing waits).
static func get_blocks(city: City) -> Array:
	var waiting: Array = PARTS.filter(func(part: Dictionary) -> bool: return part["name"] != "" and not is_open(city, part["id"]))
	if waiting.is_empty():
		return []
	var lines: Array = waiting.map(func(part: Dictionary) -> String: return "%s%s: %s" % [str(part["name"]).left(1).to_upper(), str(part["name"]).substr(1), part["when"]])
	return [{"kind": "expander", "id": "overview_to_come", "title": "What opens as the town grows (%d)" % waiting.size(), "blocks": [
		{"kind": "card", "title": "Still to come", "lines": lines, "muted": ["The town does all of this for itself meanwhile. If a matter comes up sooner, its page opens sooner."], "buttons": [{"text": "Open everything now", "action": {"action": "menus", "do": "all"}}]}]}]
