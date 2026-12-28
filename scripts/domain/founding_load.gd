class_name FoundingLoad
extends RefCounted

# What the wagons carry (2026-12-24; docs/FIRST_YEAR.md): the player's choice in the founding window,
# on top of what every founding brings. The first spring is the town's narrowest: whether three or
# four farms stand by its second month decides whether it starves or has a full store by autumn, and
# on cold land the hearths burn the farms' timber. Each load buys margin against a different danger,
# so the land and the families prepared should decide it; all are used up within the year.
#
# The load is given once at founding, to the community's store; nothing about it is saved but that.

const NONE: String = ""
const GRAIN: String = "grain"
const TIMBER: String = "timber"
const TOOLS: String = "tools"
const MIXED: String = "mixed"
const DEFAULT: String = MIXED
const ORDER: Array[String] = [MIXED, GRAIN, TIMBER, TOOLS]

const NAMES: Dictionary = {MIXED: "Some of each", GRAIN: "Grain", TIMBER: "Timber", TOOLS: "Tools"}
const NOTES: Dictionary = {
	MIXED: "a little time against every danger",
	GRAIN: "time to raise the farms before the store runs out",
	TIMBER: "farms and roofs at once, and warm hearths on cold land",
	TOOLS: "no toolmaker needed in the first year",
}

static func get_goods(load_id: String) -> Dictionary:
	return EconomyBalance.FOUNDING_LOADS.get(load_id, {})

static func apply(city: City, load_id: String) -> void:
	var goods: Dictionary = get_goods(load_id)
	for good: String in goods.keys():
		city.resources[good] = int(city.resources.get(good, 0)) + int(goods[good])

# All a town would have in store on its first morning with this load and company: what every founding brings, what
# the wagons add and what this company carries more or less of. The window shows this; apply gives the same.
static func get_first_store(load_id: String, company: Dictionary = {}) -> Dictionary:
	var store: Dictionary = {"food": EconomyBalance.STARTING_FOOD, "wood": EconomyBalance.STARTING_WOOD, "tools": EconomyBalance.STARTING_TOOLS}
	for goods: Dictionary in [FoundingCompany.get_carries(company), get_goods(load_id)]:
		for good: String in goods:
			store[good] = maxi(0, int(store.get(good, 0)) + int(goods[good]))
	return store

# "Grain: 360 food; time to raise the farms before the store runs out."
static func describe(load_id: String) -> String:
	if not NAMES.has(load_id):
		return ""
	var goods: Dictionary = get_goods(load_id)
	var parts: Array[String] = []
	for good: String in goods.keys():
		parts.append("%d %s" % [int(goods[good]), good])
	return "%s: %s. It buys %s." % [NAMES[load_id], ", ".join(parts), NOTES[load_id]] if load_id != TOOLS else "%s: %s, so there is %s." % [NAMES[load_id], ", ".join(parts), NOTES[load_id]]
