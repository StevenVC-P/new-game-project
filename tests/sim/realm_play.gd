extends RefCounted

# A stand-in player's second town, for divergence_check (--meta=daughter_towns; R2, docs/REALM.md). From the third year
# on, the first month families would go and the community can supply them, they found a town on another site of the same
# kind of land. Its leader keeps it. From then on both towns live the same days, and their carts pass between them.

const FROM_DAY: int = 2 * Calendar.DAYS_PER_YEAR
const PARENT_AT: Vector2i = Vector2i(0, 0)
const TOWN_AT: Vector2i = Vector2i(30, 0)

var calendar: Calendar = Calendar.new()
var land: Dictionary = {}
var town: City = null
var founded: int = -1
var refusals: Dictionary = {}
var before: Dictionary = {}
var family_days: int = 0
var hungry_days: int = 0
var by_year: Array = []
# The bond each month, what moved it in all, and whether the town went its own way. The dues asked: --meta=dues_<level>.
var bonds: Array = []
var why: Dictionary = {}
var left: bool = false
# Times one town was in danger and the other could have come, and times it did.
var dangers: int = 0
var stood: int = 0

func _init(site: Dictionary) -> void:
	land = site

# Called at the end of each of the first town's days.
func advance(parent: City, day: int, set_the_world: Callable) -> void:
	var month: int = calendar.current_month
	var season: String = str(calendar.get_current_season())
	calendar.advance_day()
	var turned: bool = calendar.current_month != month
	if town == null:
		if turned and day >= FROM_DAY:
			found(parent, day, set_the_world)
		return
	town.day_of_year = calendar.get_day_of_year()
	town.tick()
	for household: Household in town.households:
		family_days += 1
		hungry_days += 1 if household.short_today else 0
	var places: Array[Dictionary] = [{"city": parent, "position": Vector2(PARENT_AT) * RegionalTerrain.TILE_WORLD_UNITS}, {"city": town, "position": Vector2(TOWN_AT) * RegionalTerrain.TILE_WORLD_UNITS}]
	if not left:
		# Either town in danger, the other's fighters go if they can (--meta=stand_together); otherwise no one is sent.
		if RealmGuard.advance_day(places):
			dangers += 1
			if parent.has_meta("stand_together"):
				for ends: Array in [[parent, town], [town, parent]]:
					stood += 1 if RealmGuard.send(places, SisterTowns.get_key(ends[0]), SisterTowns.get_key(ends[1])) else 0
	if turned:
		town.advance_household_lifecycle_month(1)
		SisterTowns.advance_month(places, calendar.current_month)
		if not left:
			left = not Realm.advance_month(places).is_empty()
			bonds.append(roundi(Realm.get_bond(town)) if not left else -1)
			for term: Dictionary in town.realm.get("terms", []):
				why[term["reason"]] = snappedf(float(why.get(term["reason"], 0.0)) + float(term["weight"]), 0.1)
	if str(calendar.get_current_season()) != season:
		town.advance_household_birth_rolls_season(calendar, 1)
	if (day + 1 - founded) % Calendar.DAYS_PER_YEAR == 0:
		by_year.append(town.get_total_population())

func found(parent: City, day: int, set_the_world: Callable) -> void:
	var refusal: String = "no one would lead"
	for leader: Household in DaughterTown.get_leaders(parent):
		refusal = DaughterTown.get_why_not(parent, leader)
		if refusal != "":
			continue
		parent.global_site = PARENT_AT
		var made: City = DaughterTown.make_town(parent, DaughterTown.get_name_for(parent, leader, [parent] as Array[City]), Vector2(land["site"]), int(land["seed"]))
		for meta: StringName in parent.get_meta_list():
			if not str(meta).begins_with("_"):
				made.set_meta(meta, parent.get_meta(meta))
		made.global_site = TOWN_AT
		made.site_profile = land["profile"]
		made.local_map = (land["map"] as Array).duplicate(true)
		made.commissions_enabled = parent.commissions_enabled
		set_the_world.call(made)
		before = {"people": parent.get_total_population(), "families": parent.households.size(), "food": int(parent.resources["food"])}
		if DaughterTown.settle(parent, leader, made):
			town = made
			for dues: String in Realm.DUES:
				if parent.has_meta("dues_" + dues):
					made.realm["dues"] = dues
			founded = day + 1
			return
	# Kept short: numbers out, so the same reason counts as one.
	var reason: String = RegEx.create_from_string("[0-9]+").sub(refusal, "N", true)
	refusals[reason] = int(refusals.get(reason, 0)) + 1

func measure(parent: City) -> Dictionary:
	if town == null:
		return {"refusals": refusals}
	var trades: Dictionary = {}
	for building: Building in town.buildings:
		if building.assigned_household_id >= 0 and building.is_production_building():
			var trade: String = BuildingTiers.get_base_type(building.type)
			trades[trade] = int(trades.get(trade, 0)) + 1
	var sent: Dictionary = SisterTowns.get_deal(parent, SisterTowns.get_key(town))
	var back: Dictionary = SisterTowns.get_deal(town, SisterTowns.get_key(parent))
	return {
		"name": town.name, "founded": founded, "before": before, "went": int(parent.resources.get(DaughterTown.GONE, 0)), "people_by_year": by_year,
		"people": town.get_total_population(), "families": town.households.size(), "family_days": family_days, "hungry_days": hungry_days,
		"food": int(town.resources["food"]), "trades": trades, "steward": town.steward.duplicate(true), "compact": TownCompact.get_preset(town),
		"sent": snappedf(float(sent["sent"]), 0.1), "got_back": snappedf(float(back["sent"]), 0.1), "refusals": refusals,
		"bonds": bonds, "why": why, "left": left, "dangers": dangers, "stood": stood, "killed": [parent.defense.killed, town.defense.killed], "raids": [parent.defense.raids, town.defense.raids], "driven_off": [parent.defense.raids_driven_off, town.defense.raids_driven_off],
	}
