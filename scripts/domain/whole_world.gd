class_name WholeWorld
extends RefCounted

# Everything built and not yet balanced, in one choice (the founding window, and Town rules for a town already
# founded): the product lines with the ways of life, halls and needs that come with them, raids fought out with the
# crown's wars and nations of one's own, common works the player commissions and families site, and standing
# policies. Off unless chosen: each part keeps its own saved switch, so nothing more is saved.

const TITLE: String = "The whole world (trial, not yet balanced)"
const NOTE: String = "Every craft, second crafts at home, masters and their ways, seven kinds of need, ways of life, halls, great families, wars and nations."

static func is_on(city: City) -> bool:
	return city != null and ProductLines.is_on(city) and city.defense.battles and city.commissions_enabled and city.policies_enabled

static func turn_on(city: City) -> void:
	ProductLines.turn_on(city)
	SecondCraft.turn_on(city)
	TownOrders.turn_on(city)
	TownMasters.turn_on(city)
	TownSteward.turn_on(city)
	DaughterTown.turn_on(city)
	ForeignAffairs.turn_on(city)
	TradeLands.turn_on(city)
	city.defense.battles = true
	city.commissions_enabled = true
	TownPolicies.set_enabled(city, true)
