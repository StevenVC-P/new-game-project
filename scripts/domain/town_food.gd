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
	for kind: String in city.food_mix:
		var amount: float = float(city.food_mix[kind])
		var lost: float = amount * float(EconomyBalance.FOOD_SPOIL_PER_DAY.get(kind, 0.0))
		city.food_mix[kind] = amount - lost
		spoiling += lost
	city.food_spoil_owed += spoiling
	var whole: int = mini(int(floor(city.food_spoil_owed + 0.000001)), int(city.resources.get("food", 0)))
	if whole > 0:
		TownLedger.lose(city, "food", whole, "spoiled")
		city.food_spoil_owed -= whole
		city.food_spoiled += whole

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
		var amount: float = float(city.food_mix.get(kind, 0.0))
		var taken: float = minf(amount, missing)
		city.food_mix[kind] = amount - taken
		missing -= taken

# The food the store will lose to spoiling over the coming days, at today's make-up.
static func get_expected_loss(city: City, days: int) -> float:
	var loss: float = 0.0
	for kind: String in city.food_mix:
		loss += float(city.food_mix[kind]) * (1.0 - pow(1.0 - float(EconomyBalance.FOOD_SPOIL_PER_DAY.get(kind, 0.0)), days))
	return loss
