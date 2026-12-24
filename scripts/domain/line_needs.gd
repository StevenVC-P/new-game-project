class_name LineNeeds
extends RefCounted

# Resources behind other resources (owner, 2026-12-23: "you can't build a mine without lumber to hold the
# cave up"). With the product lines on, raising hand work to a workshop, and a workshop to a specialised
# building, takes goods other trades make: beams and rope for a mine, bricks or stone for a furnace,
# millstones for a mill (EconomyBalance.LINE_BUILD_NEEDS, LINE_SPECIALTY_NEEDS). Hand work never does, so
# nothing is out of reach for good: every lock opens from hand work up.
#
# Each entry lists one or more ways to meet it, best first; the first the town holds or makes is used. With
# none, families put the work off, and the goods it waits for draw others to make them (ProductLines.WAITS).
# A mine's roof also needs holding up from then on: out of beams it falls to a hand-dug pit's pace
# (EconomyBalance.LINE_PROPS).

static func get_options(base_type: String, specialty: String = "") -> Array:
	if specialty != "":
		return EconomyBalance.LINE_SPECIALTY_NEEDS.get(specialty, [])
	return EconomyBalance.LINE_BUILD_NEEDS.get(base_type, [])

static func has_good(city: City, good: String, amount: int) -> bool:
	return ProductLines.get_stock(city, good) >= amount or ProductLines.is_made_here(city, good)

static func is_met(city: City, needs: Dictionary) -> bool:
	return needs.keys().all(func(good: String) -> bool: return has_good(city, good, int(needs[good])))

static func is_locked(city: City, options: Array) -> bool:
	return ProductLines.is_on(city) and not options.is_empty() and not options.any(func(needs: Dictionary) -> bool: return is_met(city, needs))

# The way the town would meet a need: one all in store, else one it can make, else the first.
static func pick(city: City, options: Array) -> Dictionary:
	if options.is_empty() or not ProductLines.is_on(city):
		return {}
	for needs: Dictionary in options:
		if needs.keys().all(func(good: String) -> bool: return ProductLines.get_stock(city, good) >= int(needs[good])):
			return needs
	for needs: Dictionary in options:
		if is_met(city, needs):
			return needs
	return options[0]

# A building's cost with what its trade needs from others; the cost alone with the lines off.
static func add_to_cost(city: City, base_type: String, cost: Dictionary, specialty: String = "") -> Dictionary:
	var needs: Dictionary = pick(city, get_options(base_type, specialty))
	if needs.is_empty():
		return cost
	var total: Dictionary = cost.duplicate()
	for good: String in needs:
		total[good] = int(total.get(good, 0)) + int(needs[good])
	return total

# A family held up by a lock: what it lacks counts as waited for, which draws families to make it. Only
# while the town's food is secure: a workshop to come is no reason to leave the fields (without this a
# fertile valley town starved over its beams and bricks).
static func note_waiting(city: City, options: Array) -> void:
	if FamilyInitiative.get_food_insecurity(city) > EconomyBalance.LINE_FOOD_INSECURITY_MAX:
		return
	var waits: Dictionary = ProductLines.get_table(city, ProductLines.WAITS)
	var noted: Dictionary = {}
	for needs: Dictionary in options:
		for good: String in needs:
			if not noted.has(good) and not has_good(city, good, int(needs[good])):
				noted[good] = true
				waits[good] = maxi(int(waits.get(good, 0)), EconomyBalance.LINE_LOCK_WAIT_DAYS)

static func describe(options: Array) -> String:
	var ways: Array[String] = []
	for needs: Dictionary in options:
		var parts: Array[String] = []
		for good: String in needs:
			parts.append("%d %s" % [int(needs[good]), ProductLines.name_good(good)])
		ways.append(", ".join(parts))
	return "; or ".join(ways)

# Whether a dug mine stands without the timber that holds its roof.
static func lacks_props(city: City, building: Building) -> bool:
	var props: String = str(EconomyBalance.LINE_PROPS.get(BuildingTiers.get_base_type(building.type), ""))
	return props != "" and not building.is_tier0() and ProductLines.is_on(city) and ProductLines.get_stock(city, props) <= 0
