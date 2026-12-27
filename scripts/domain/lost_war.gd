class_name LostWar
extends RefCounted

# What a town pays that rose against its crown and was beaten (TownFront.end_siege). It used to lose some goods and
# nothing else, so a careless leader could declare the town free every year, lose every time, and be no worse off
# (docs/M1_BALANCE.md, 11). Now:
# - soldiers are quartered on it for two years, and eat and burn at its cost;
# - nobody rises while they are there;
# - families remember who led them into it: most of all those who hold with order, least those who would rather lose
#   free than live ruled.
#
# On TownDefense.front["quartered"]: {"men", "until" (day), "by"}; no key when there are none.

const KEY: String = "quartered"
const WHY: String = "the leaders led the town into a war it lost"

static func begin(city: City, by: String) -> void:
	var men: int = ceili(TownFront.get_army_size(city.households.size()) * EconomyBalance.WAR_QUARTERED_PART)
	city.defense.front[KEY] = {"men": men, "until": city.construction.day + EconomyBalance.WAR_QUARTERED_DAYS, "by": by}
	for household: Household in city.households:
		var felt: float = EconomyBalance.WAR_LOST_TRUST
		for value: String in EconomyBalance.WAR_LOST_LEANS:
			felt += float(EconomyBalance.WAR_LOST_LEANS[value]) * HouseholdCharacter.get_strength(household, value)
		city.social.adjust_trust(household, -maxf(0.0, felt), WHY)

static func is_quartered(city: City) -> bool:
	return city.defense.front.has(KEY)

static func get_men(city: City) -> int:
	return int((city.defense.front.get(KEY, {}) as Dictionary).get("men", 0))

static func get_food_a_month(men: int) -> int:
	return roundi(men * EconomyBalance.WAR_SOLDIER_EATS * Calendar.DAYS_PER_MONTH)

static func get_wood_a_month(men: int) -> int:
	return roundi(men * EconomyBalance.WAR_SOLDIER_BURNS * Calendar.DAYS_PER_MONTH)

# With TownFront's month. A town under another crown, or free of any, has no one's garrison left in it.
static func advance_month(city: City) -> void:
	if not is_quartered(city):
		return
	if city.construction.day >= int(city.defense.front[KEY]["until"]):
		city.settlement.record("quartered_%d" % city.construction.day, "The soldiers of %s left the town" % city.defense.front[KEY]["by"])
		leave(city)
		return
	TownLedger.lose(city, "food", mini(get_food_a_month(get_men(city)), int(city.resources.get("food", 0))), WHY_LOST)
	TownLedger.lose(city, "wood", mini(get_wood_a_month(get_men(city)), int(city.resources.get("wood", 0))), WHY_LOST)

const WHY_LOST: String = "quartered"

static func leave(city: City) -> void:
	city.defense.front.erase(KEY)

# What a rising would cost if it failed, for the card that offers it.
static func describe_price(city: City) -> String:
	var men: int = ceili(TownFront.get_army_size(city.households.size()) * EconomyBalance.WAR_QUARTERED_PART)
	return "If it's beaten they take what they can carry, and %d soldiers stay two years, eating %d food a month." % [men, get_food_a_month(men)]

static func get_cards(city: City) -> Array[Dictionary]:
	if not is_quartered(city):
		return []
	var men: int = get_men(city)
	var months: int = ceili(float(int(city.defense.front[KEY]["until"]) - city.construction.day) / Calendar.DAYS_PER_MONTH)
	return [{"priority": 50, "title": "Soldiers quartered on the town", "lines": ["%d soldiers of %s eat %d food and burn %d wood of the town's each month. They leave in %d month%s." % [men, city.defense.front[KEY]["by"], get_food_a_month(men), get_wood_a_month(men), months, "" if months == 1 else "s"]], "buttons": []}]
