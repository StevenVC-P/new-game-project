class_name SprintDefaults
extends RefCounted

# Fixes the 2026-11-27 sprint measured and plays by default (docs/ARCHITECTURE.md, Sprint defaults).
# Each was a city meta that turned it on; now it is on unless the city has the meta "no_<name>". The
# old meta still reads as on, so harness command lines that name it keep working. Every other
# experimental switch stays off by default. Evidence: docs/sprint/results/TM2_measure.md, TM3_measure.md.
const ALL: Array[String] = [
	# A holding the community's tools can't keep up is kept up from its family's own (TOOLS2).
	TownMarket.UPKEEP_TOOLS_REACH,
	# A toolmaker nobody works doesn't count as making tools, so the tool gap shows (TOOLS2).
	FamilyInitiative.VACANT_NOT_PRODUCER,
	# Newcomers are held back by families actually going hungry, not the commons table (FOOD2).
	HouseholdMigration.ARRIVALS_READ_HUNGER,
	# Woods, water or pasture work whose land has given out is reviewed, as timber's is (FOOD2).
	OccupationReview.LAND_FAILING_REVIEW,
	# The calling card says what the new work would draw in tools; text only (LEAD3; owner, 2026-12-14).
	ToolOutlook.CALLING_COST_META,
	# The food, wood and tool work a town lacks comes before houses and other work.
	EssentialsFirst.SWITCH,
	# The player may ask for, buy or levy what the common store lacks and families hold.
	CommonCall.SWITCH,
	# The player may send wagons to the market town, led by a family of their choosing.
	WagonTrain.SWITCH,
	# The player may set a rule for the town's woods; felled freely until one is set.
	CommonWoods.SWITCH,
	# How many at a trade is too many is counted against the town's size (24 towns, docs/MIDDLE_YEARS.md).
	FamilyInitiative.CROWDING_BY_SIZE,
	# Each year's end is told on the Overview: who the town stood on, and what the player's decisions did.
	YearTale.SWITCH,
	# Help to a family that lacked it is relief, not favour, and is held against it for a year only.
	TownSocial.FAIR_RELIEF,
	# Wood and stone are of the kinds the land gives, and walls can be of earth (docs/LOCAL_MATERIALS.md).
	LocalMaterials.SWITCH,
]

static func is_on(city: Object, name: String) -> bool:
	return not city.has_meta(get_off_meta(name))

static func get_off_meta(name: String) -> String:
	return "no_" + name

# Plays a town as before these defaults, but for those named in `except` (turned back on): the pinned
# reference towns, and tests comparing a fix on against off.
static func turn_all_off(city: Object, except: Array = []) -> void:
	for name: String in ALL:
		if except.has(name):
			city.remove_meta(get_off_meta(name))
		else:
			city.set_meta(get_off_meta(name), true)
