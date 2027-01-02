class_name WholeWorld
extends RefCounted

# The whole game, as every town is founded with it (main.gd, whole_world). A bare City, as tests and older
# measurements make it, has none of it: the product lines with the ways of life, halls and needs that come with them, raids fought out with the
# crown's wars and nations of one's own, common works the player commissions and families site, and standing
# policies. Each part keeps its own saved switch, so nothing more is saved.

static func is_on(city: City) -> bool:
	return city != null and ProductLines.is_on(city) and city.defense.battles and city.commissions_enabled and city.policies_enabled

# The parts read through has_part.
const PARTS: Array[String] = ["urb1_water", "family_favours", "next_door", "empties_cost", "marked_land", "hearths_warm_in_part", "tools_outlook", "tools_deficit_work", "pol1f_cohesion", "realm_ties", "word_home", "great_quarrels", "lived_by", "house_influence", "free_coin", "trade_wake", "land_ways", "land_companies", "kept_catch", "monuments", "ages", "silence_counts", "ground_quarrels", "ground_marks", "bargains", "town_life", "people_wants", "town_exports", "price_fades"]

# A part with no switch of its own to save: on in every whole world, unless a comparison run turns it off with the
# meta "no_<part>", and on in a bare city that has the part's own meta.
static func has_part(city: City, part: String) -> bool:
	return city != null and (city.has_meta(part) or (is_on(city) and not city.has_meta("no_" + part)))

static func turn_on(city: City) -> void:
	ProductLines.turn_on(city)
	SecondCraft.turn_on(city)
	TownOrders.turn_on(city)
	TownMasters.turn_on(city)
	TownSteward.turn_on(city)
	DaughterTown.turn_on(city)
	ForeignAffairs.turn_on(city)
	TradeLands.turn_on(city)
	if not city.has_meta("no_living_world"):
		WorldTowns.turn_on(city)
	FamilyMarket.turn_on(city)
	if not city.has_meta("no_mood"):
		TownMood.turn_on(city)
	if not city.has_meta("no_tenure"):
		TownTenure.turn_on(city)
	if not city.has_meta("no_charter"):
		TownCharter.turn_on(city)
	if not city.has_meta("no_hired"):
		HiredHands.turn_on(city)
	city.makes_do = not city.has_meta("no_making_do")
	if not city.has_meta("no_rot"):
		TownFood.turn_on_rot(city)
	TownRecord.turn_on(city)
	if not city.has_meta("no_good_name"):
		GoodName.turn_on(city)
	if not city.has_meta("no_quarters"):
		TownQuarters.turn_on(city)
	if not city.has_meta("no_laws"):
		TownLaws.turn_on(city)
	if not city.has_meta("no_works"):
		GreatWorks.turn_on(city)
	city.defense.battles = true
	city.commissions_enabled = true
	TownPolicies.set_enabled(city, true)
