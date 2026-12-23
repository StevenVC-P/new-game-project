class_name Industries
extends RefCounted

# Industries wave 1 (docs/INDUSTRIES.md; brief docs/sprint/briefs/IND1_industries.md). Crafts that
# grow out of household needs, each behind its own city meta, default off, so a town without the
# meta plays exactly as before:
#
# - "ind1_cloth" (IND1a): wool is spun and woven before anyone wears it. The hand loom and weaver's
#   shed make clothing from wool, families spin and weave at home as side work
#   (HouseholdEconomy), and wear their own cloth first (HomeLadder).
# - "ind1_needs" (IND1a): clothing and household goods are counted honestly: a fractional daily
#   draw with the remainder carried, and homes reached by the share of the last
#   LADDER_SOFT_GOODS_KEEP_DAYS of draw that was met (City.resolve_soft_needs).
# - "ind1_pottery" (IND1b; meant to run with "ind1_needs"): the firing pit and potter's kiln make
#   pots from the clay underfoot (TownDeposits) and wood. Pots are household goods; pots in the
#   store are jars that keep food (TownFood), break, and are kept back from homes while the store's
#   food needs them (TownFood.get_jars_wanted). Off, pottery meets no need.
#
# The switches are comparison metas, as every comparison switch is: they are set on a town before
# play and are not saved.

const META_CLOTH: String = "ind1_cloth"
const META_NEEDS: String = "ind1_needs"
const META_POTTERY: String = "ind1_pottery"
const POTTERY: String = "pottery"
# The trades that exist only under a meta, and the meta each needs.
# The bloomery (C3a) is IronLine's: offered while the iron line is on, by its meta or its saved stage
# (the Town rules trial sets only the stage), in is_offered; the mine and collier (C3b) once it splits.
const TRADE_META: Dictionary = {"weaver": META_CLOTH, "potter": META_POTTERY}
# The good each such trade works, and the home ladder need its own home would meet.
const TRADE_INPUT: Dictionary = {"weaver": "wool", "potter": "wood"}
const TRADE_OWN_NEED: Dictionary = {"weaver": "clothing", "potter": "goods"}

static func is_cloth_on(city: City) -> bool:
	return city.has_meta(META_CLOTH) or ProductLines.is_on(city)

static func is_needs_on(city: City) -> bool:
	return city.has_meta(META_NEEDS) or ProductLines.is_on(city)

static func is_pottery_on(city: City) -> bool:
	return city.has_meta(META_POTTERY) or ProductLines.is_on(city)

# Whether a trade (a tier 1 type, or its hand work) is open in this town: every trade but the
# wave's own, and those only under their meta.
static func is_offered(city: City, building_type: String) -> bool:
	var base: String = BuildingTiers.get_base_type(building_type)
	# One building makes a family of goods under the lines, so the trades those took in close.
	if ProductLines.TAKEN_IN.has(base) and ProductLines.is_on(city):
		return false
	if base == Building.BUILDING_BLOOMERY:
		return city != null and IronLine.is_on(city)
	# The mine and the collier (C3b) only once the line splits.
	if base == Building.BUILDING_MINE or base == Building.BUILDING_COLLIER:
		return city != null and IronLine.is_split(city)
	if ProductLines.is_line_trade(base):
		return city != null and ProductLines.is_offered(city, base)
	if not TRADE_META.has(base):
		return true
	# The product lines bring cloth and pottery with them.
	return city != null and (city.has_meta(str(TRADE_META[base])) or ProductLines.is_on(city))

# A good that must be worked before it meets a need (wool into clothing): under ind1_cloth it
# meets no need as it is (EconomyBalance.WORKED_BEFORE_USE).
static func is_worked_before_use(city: City, good: String) -> bool:
	return is_cloth_on(city) and EconomyBalance.WORKED_BEFORE_USE.has(good)
