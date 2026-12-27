class_name SettlersChest
extends RefCounted

# Stores put by for a town not founded yet (docs/REALM.md). A founding needs food, wood and tools that settlers seldom own
# and a town living by its market seldom has in common. The player may have some of what the community can spare locked
# away each month. What is in the chest is no use to anyone here: it does not feed, warm or mend. Families who go hungry
# beside a full chest hold it against the leaders, the venturesome less than the rest.
#
# City.settlers_chest: {"pace": one of PACES, and what it holds of each good}; empty until the player first asks for it.

const NONE: String = "none"
const SOME: String = "some"
const ALL: String = "all"
const PACES: Dictionary = {NONE: 0.0, SOME: 0.25, ALL: 1.0}

static func is_on(city: City) -> bool:
	return DaughterTown.is_on(city)

static func get_pace(city: City) -> String:
	return str(city.settlers_chest.get("pace", NONE))

static func get_held(city: City, good: String) -> int:
	return int(city.settlers_chest.get(good, 0))

static func is_empty(city: City) -> bool:
	return DaughterTown.get_needs().keys().all(func(good: String) -> bool: return get_held(city, good) <= 0)

static func is_full(city: City) -> bool:
	var needs: Dictionary = DaughterTown.get_needs()
	return needs.keys().all(func(good: String) -> bool: return get_held(city, good) >= int(needs[good]))

# What the community can lock away of a good without touching what the town lives on.
static func get_spare(city: City, good: String) -> int:
	var kept: int = int(city.influence.get_protected_reserve().get(good, 0))
	if good == "food":
		kept = int(ceil(float(city.get_food_consumption_for_population(city.get_total_population())) * EconomyBalance.CHEST_FOOD_DAYS_KEPT))
	elif good == "wood":
		kept = maxi(kept, TownFuel.get_reserve(city, "wood"))
	return maxi(0, TownLedger.get_community(city, good) - kept)

# Each month: something put by, or a grudge over what is.
static func review_month(city: City) -> void:
	if city.settlers_chest.is_empty():
		return
	var hungry: Array[Household] = city.households.filter(func(household: Household) -> bool: return household.short_days_this_month > 0)
	if not hungry.is_empty():
		if get_held(city, "food") > 0:
			for household: Household in hungry:
				var venture: int = HouseholdCharacter.get_strength(household, "daring") + HouseholdCharacter.get_strength(household, "hopeful")
				city.social.adjust_trust(household, -EconomyBalance.CHEST_RESENTED / (1.0 + venture), "food locked away for settlers")
		return
	var part: float = float(PACES[get_pace(city)])
	var needs: Dictionary = DaughterTown.get_needs()
	for good: String in needs:
		var put: int = mini(int(floor(get_spare(city, good) * part)), int(needs[good]) - get_held(city, good))
		if put > 0:
			city.remove_resource(good, put, "put by for settlers")
			city.settlers_chest[good] = get_held(city, good) + put

static func open(city: City) -> void:
	for good: String in DaughterTown.get_needs():
		if get_held(city, good) > 0:
			city.add_resource(good, get_held(city, good), "from the settlers' chest")
	city.settlers_chest = {"pace": NONE}

static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"pace":
			if PACES.has(str(option.get("pace", ""))):
				city.settlers_chest["pace"] = option["pace"]
		"open":
			open(city)

# --- What the player reads --------------------------------------------------------------------------

static func describe(city: City) -> String:
	var needs: Dictionary = DaughterTown.get_needs()
	return ", ".join(needs.keys().map(func(good: String) -> String: return "%d of %d %s" % [get_held(city, good), int(needs[good]), good]))

static func get_card(city: City) -> Dictionary:
	var pace: String = get_pace(city)
	var lines: Array = ["Stores locked away for a town not founded yet."]
	if not is_empty(city):
		lines.append("It holds %s." % describe(city))
	var buttons: Array = []
	for choice: Array in [[NONE, "Put nothing by", ""], [SOME, "A quarter of what can be spared", "Each month, from the community's part, once the town has food for %d days." % EconomyBalance.CHEST_FOOD_DAYS_KEPT], [ALL, "All that can be spared", "Families go hungry beside it sooner, and will say so."]]:
		var button: Dictionary = {"text": choice[1], "toggle": true, "active": pace == choice[0], "action": {"action": "settlers_chest", "do": "pace", "pace": choice[0]}}
		if choice[2] != "":
			button["detail"] = choice[2]
		buttons.append(button)
	if not is_empty(city):
		buttons.append({"text": "Open it for the town", "detail": "All of it goes back to the common store.", "action": {"action": "settlers_chest", "do": "open"}})
	return {"kind": "card", "title": "The settlers' chest", "tag": "full" if is_full(city) else "", "lines": lines, "buttons": buttons}
