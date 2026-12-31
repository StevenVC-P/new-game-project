class_name SidebarPurpose
extends RefCounted

# What each page is for, at its top (docs/TOWN_UI.md, Who decides). Someone who has played other town games comes looking
# for the button that places a farm; what they need to be told on every page is which decisions are theirs and which are
# the families'. In the first year both sides are spelled out; after it one sentence is left.

const PAGES: Dictionary = {
	"families": {"text": "Everyone who lives here, and why they do what they do.",
		"yours": "read them, help one in need, and learn who would back what you ask.",
		"theirs": "choose their work, make their homes, and decide whether to stay."},
	"planning": {"text": "The land, and what the town builds together.",
		"yours": "open land for homes, fields and clearing, and ask for common works.",
		"theirs": "pick their own spot on it, and do the building."},
	"community": {"text": "How you lead people who make up their own minds.",
		"yours": "say what comes first, what is shared, and what the town believes in.",
		"theirs": "agree, grumble or refuse, and remember what you did."},
	"trade": {"text": "What the town buys and sells beyond its own fields.",
		"yours": "choose which offers to take, and what to look for.",
		"theirs": "make the goods, and set the price by what they lack."},
}

# Where the player builds the town (FounderBuilds).
const BUILDER_PLANNING: Dictionary = {
	"yours": "place houses and workplaces, say on what terms families have them, and ask for common works.",
	"theirs": "choose which to take up, do the building, and ask when nothing suits them."}

static func get_block(city: City, page: String) -> Dictionary:
	var words: Dictionary = PAGES[page]
	var block: Dictionary = {"kind": "purpose", "text": words["text"]}
	if city.influence.enabled and city.construction.day <= Calendar.DAYS_PER_YEAR:
		block["yours"] = words["yours"]
		block["theirs"] = words["theirs"]
		if page == "planning" and FounderBuilds.is_on(city):
			block.merge(BUILDER_PLANNING, true)
	return block
