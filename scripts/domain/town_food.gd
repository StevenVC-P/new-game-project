class_name TownFood
extends RefCounted

# Kinds of food (sprint S10, master roadmap Phase 2): several foods meet the one need for food, and
# they keep differently. The store still holds "food", which everything eats, buys, shares and counts
# as before; this keeps its make-up beside it (City.food_mix: kind -> amount) and lets each kind spoil
# at its own rate. Grain keeps for years; vegetables and pulses for some months; fish and game, dried
# or smoked, for less. Each workplace's food is of its kind; food the town gets otherwise (traders,
# grants) counts as grain, and what is eaten or given away goes most perishable first. Spoiled food
# leaves the store and its owners' shares alike (TownLedger.lose). Larders are a family's eating in
# hand and do not spoil here. Numbers in EconomyBalance (Food kinds).
#
# Jars (IND1b, meta "ind1_pottery"; Industries): pots in the store hold food. What storehouse roofs
# don't cover, jars cover, JAR_FOOD_KEPT a jar, and it spoils at JAR_SPOIL_FACTOR of the open rate.
# The store keeps the jars its uncovered food fills before homes get pots (get_jars_wanted, read by
# City.get_need_good_amount), and jars in use break (break_jars). Off, nothing here changes.

const GRAIN: String = "grain"

static func kind_of(building_type: String) -> String:
	return str(EconomyBalance.FOOD_KIND_OF.get(building_type, EconomyBalance.FOOD_KIND_OF.get(BuildingTiers.get_base_type(building_type), GRAIN)))

# A workplace's food joins the store as its kind (City.apply_building_production).
static func note_made(city: City, building: Building, amount: int) -> void:
	if amount <= 0:
		return
	var kind: String = kind_of(building.type)
	city.food_mix[kind] = float(city.food_mix.get(kind, 0.0)) + amount

static func get_mix_total(city: City) -> float:
	var total: float = 0.0
	for kind: String in city.food_mix:
		total += float(city.food_mix[kind])
	return total

# Daily, after the day's work: the make-up follows what the store holds, then each kind spoils.
static func advance_day(city: City) -> void:
	reconcile(city)
	var spoiling: float = 0.0
	var kept: float = get_kept_factor(city)
	for kind: String in city.food_mix:
		var amount: float = float(city.food_mix[kind])
		var lost: float = amount * float(EconomyBalance.FOOD_SPOIL_PER_DAY.get(kind, 0.0)) * kept
		city.food_mix[kind] = amount - lost
		spoiling += lost
	city.food_spoil_owed += spoiling
	var whole: int = mini(int(floor(city.food_spoil_owed + 0.000001)), int(city.resources.get("food", 0)))
	if whole > 0:
		TownLedger.lose(city, "food", whole, "spoiled")
		city.food_spoil_owed -= whole
		city.food_spoiled += whole
	break_jars(city)

# The make-up matches the store: food gone (eaten, given, bought away, lost) comes out of the most
# perishable kinds first; food come from elsewhere is grain.
static func reconcile(city: City) -> void:
	var stock: float = float(int(city.resources.get("food", 0))) - city.food_spoil_owed
	var difference: float = stock - get_mix_total(city)
	if difference > 0.0:
		city.food_mix[GRAIN] = float(city.food_mix.get(GRAIN, 0.0)) + difference
		return
	var missing: float = -difference
	for kind: String in EconomyBalance.FOOD_EATEN_FIRST:
		if missing <= 0.0:
			break
		if EconomyBalance.LINE_FOODS.has(kind) and not city.food_mix.has(kind):
			continue
		var amount: float = float(city.food_mix.get(kind, 0.0))
		var taken: float = minf(amount, missing)
		city.food_mix[kind] = amount - taken
		missing -= taken

# The food the store will lose to spoiling over the coming days, at today's make-up.
static func get_expected_loss(city: City, days: int) -> float:
	var loss: float = 0.0
	var kept: float = get_kept_factor(city)
	for kind: String in city.food_mix:
		loss += float(city.food_mix[kind]) * (1.0 - pow(1.0 - float(EconomyBalance.FOOD_SPOIL_PER_DAY.get(kind, 0.0)) * kept, days))
	return loss

# How fast the store spoils against the open rate: the share of it kept under storehouse roofs
# spoils at STOREHOUSE_SPOIL_FACTOR; under ind1_pottery the share of the rest in jars at
# JAR_SPOIL_FACTOR.
static func get_kept_factor(city: City) -> float:
	var total: float = get_mix_total(city)
	if total <= 0.0:
		return 1.0
	var covered: float = clampf(get_roofed(city) / total, 0.0, 1.0)
	var factor: float = 1.0 - covered * (1.0 - EconomyBalance.STOREHOUSE_SPOIL_FACTOR)
	if not Industries.is_pottery_on(city):
		return factor
	# Casks and baskets (ProductLines) keep what roofs and jars don't; nothing off.
	factor -= ProductLines.get_kept_by_containers(city, total)
	var jarred: float = minf(maxf(0.0, total - get_roofed(city)), float(get_jars_in_use(city)) * EconomyBalance.JAR_FOOD_KEPT)
	return factor - jarred / total * (1.0 - EconomyBalance.JAR_SPOIL_FACTOR)

# The food storehouse roofs can keep.
static func get_roofed(city: City) -> float:
	var roofs: int = 0
	for building: Building in city.buildings:
		roofs += 1 if building.type == "storehouse" else 0
	return roofs * EconomyBalance.STOREHOUSE_FOOD_KEPT

# The jars the store's food would fill beyond what roofs keep (0 off): the pots kept back from homes.
static func get_jars_wanted(city: City) -> int:
	if not Industries.is_pottery_on(city):
		return 0
	var open: float = get_mix_total(city) - get_roofed(city)
	return int(ceil(open / EconomyBalance.JAR_FOOD_KEPT - 0.000001)) if open > 0.0 else 0

# The pots in the store holding food: as many as it has, up to what its food fills.
static func get_jars_in_use(city: City) -> int:
	return mini(maxi(0, int(city.resources.get(Industries.POTTERY, 0))), get_jars_wanted(city))

# Daily, under ind1_pottery: jars in use break at JAR_BREAK_PER_YEAR, the fraction carried
# ("break_owed"), as everyone's goods are lost (TownLedger.lose).
static func break_jars(city: City) -> void:
	var jars: int = get_jars_in_use(city)
	if jars <= 0:
		return
	var owed: float = float(city.pottery.get("break_owed", 0.0)) + float(jars) * EconomyBalance.JAR_BREAK_PER_YEAR / float(Calendar.DAYS_PER_YEAR)
	var whole: int = mini(int(floor(owed + 0.000001)), jars)
	if whole > 0:
		TownLedger.lose(city, Industries.POTTERY, whole, "broken")
		city.pottery["broken"] = int(city.pottery.get("broken", 0)) + whole
		owed -= whole
	city.pottery["break_owed"] = owed
