class_name RealmGuard
extends RefCounted

# One of the player's towns stands with another (docs/REALM.md, R6). A band or an army is seen days before it comes; a
# town near enough can send fighters, and it is the player who says so.
#
# - Those who go are families that can spare someone, with the best arms their town has. They are gone for the road there,
#   the wait, and the road home. Their town feeds them on the way, works without them, and stands with fewer at home.
# - They fight beside the town's own (TownBattle.make_guard). Who falls is lost to the family that sent them.
# - A town that was stood by remembers it, and so does one that was beaten while the player's other fighters stayed home.
# - A keeper who isn't loyal keeps its fighters, unless it holds with arms. A town that refuses the player sends no one.
#
# Kept in City.realm. Of a town in danger: "guests" ([{"id", "from", "fighter"}]), "fates" ({id: what befell it}, once
# they have fought), "held" (whether the town won), "alone" (true while help could come and none was sent), "beaten". Of a town that sent some: "lent"
# ([{"id", "to", "name", "family", "gear", "role", "armour", "grown_child", "days", "back"}], "back" -1 until they
# start home). Of both: "dangers" (what the pages show) and "tale" ({"until", "lines"}).

const FIRST_GUEST: int = -1000
const COMPANY: String = "company"

static func is_on(city: City) -> bool:
	return Realm.is_on(city) and TownBattle.is_on(city)

static func get_guests(city: City) -> Array:
	return city.realm.get("guests", [])

static func is_guest(household_id: int) -> bool:
	return household_id <= FIRST_GUEST

# The fighters from other towns, for the town's guard and for its forecast. Their arms are their own town's to lose.
static func get_fighters(city: City) -> Array[Dictionary]:
	var fighters: Array[Dictionary] = []
	for guest: Dictionary in get_guests(city):
		fighters.append((guest["fighter"] as Dictionary).duplicate(true))
	return fighters

# --- Sending ------------------------------------------------------------------------------------------------------------

static func find(places: Array[Dictionary], key: String) -> Dictionary:
	for place: Dictionary in places:
		if SisterTowns.get_key(place["city"]) == key:
			return place
	return {}

static func get_food(ids: Array[int], days: int) -> int:
	return ids.size() * days * 2 * EconomyBalance.MARCH_FOOD

# Why a town can't or won't send fighters to another, "" when it will.
static func get_bar(from: Dictionary, to: Dictionary) -> String:
	var city: City = from["city"]
	var town: City = to["city"]
	if not is_on(city) or not is_on(town) or city == town or not town.defense.is_band_coming():
		return "No one is in danger there."
	var days: int = SisterTowns.get_days(from, to)
	if days > town.defense.raid_day - town.construction.day:
		return "It is %s away: they would come too late." % TownPetitions.plural(days, "day", "days")
	if city.defense.is_band_coming():
		return "It is in danger itself."
	if Realm.is_refusing(city):
		return "It refuses you."
	var keeper: Household = TownSteward.get_keeper(city)
	if keeper != null and float(TownSteward.get_loyalty(city, keeper)["score"]) < 0.0 and TownSteward.get_view(keeper).get("outsiders", "") != "arm":
		return "%s keeps its fighters at home." % FamilyNames.get_full(city, keeper)
	if TownMarch.is_out(city) or city.households.any(func(household: Household) -> bool: return WarWounds.is_away(household)):
		return "Its fighters are already away."
	var ids: Array[int] = TownMarch.choose(city, COMPANY)
	if ids.is_empty():
		return "No family can spare anyone."
	if TownLedger.get_community(city, "food") < get_food(ids, days):
		return "It has too little food for the road."
	return ""

static func send(places: Array[Dictionary], from_key: String, to_key: String) -> bool:
	var from: Dictionary = find(places, from_key)
	var to: Dictionary = find(places, to_key)
	if from.is_empty() or to.is_empty() or get_bar(from, to) != "":
		return false
	var city: City = from["city"]
	var town: City = to["city"]
	var days: int = SisterTowns.get_days(from, to)
	var ids: Array[int] = TownMarch.choose(city, COMPANY)
	var gone: int = maxi(0, town.defense.raid_day - town.construction.day) + days + 1
	city.remove_resource("food", get_food(ids, days), "marched")
	if not town.realm.has("guests"):
		town.realm["guests"] = []
	if not city.realm.has("lent"):
		city.realm["lent"] = []
	var names: Array[String] = []
	for fighter: Dictionary in TownBattle.assign(city, [], ids):
		var household: Household = city.get_household_by_id(int(fighter["household_id"]))
		var gear: Array[String] = []
		for good: String in fighter["gear"]:
			if ProductLines.get_stock(city, good) > 0:
				TownLedger.lose(city, good, 1, "went_to_war")
				gear.append(good)
		var id: int = FIRST_GUEST - (town.realm["guests"] as Array).size()
		(city.realm["lent"] as Array).append({"id": id, "to": to_key, "name": town.name, "family": household.id, "gear": gear, "role": fighter["role"], "armour": fighter["armour"], "grown_child": WarWounds.sends_grown_child(household), "days": days, "back": -1})
		WarWounds.send_away(household, gone)
		var guest: Dictionary = fighter.duplicate(true)
		guest["household_id"] = id
		guest["gear"] = [] as Array[String]
		(town.realm["guests"] as Array).append({"id": id, "from": city.name, "fighter": guest})
		names.append(city.get_household_label(household.id))
	city.settlement.record("lent_%s_%d" % [town.name, city.construction.day], "%s sent fighters to stand with %s" % [", ".join(names), town.name])
	city.update_worker_counts()
	see(places)
	return true

# --- The fight ----------------------------------------------------------------------------------------------------------

# How the fight at the town's gates went for them (WarWounds.bring_home): {guest id: fate}.
static func on_fight(city: City, fates: Dictionary, won: bool) -> void:
	if not get_guests(city).is_empty():
		city.realm["fates"] = fates
		city.realm["held"] = won
	if not won and bool(city.realm.get("alone", false)):
		city.realm["beaten"] = true

# --- The day (main.run_simulation_day), after every town has lived it -----------------------------------------------------

# Returns true when a town is newly in danger and another could help it: the player is told at once.
static func advance_day(places: Array[Dictionary]) -> bool:
	for place: Dictionary in places:
		come_home(place["city"], places)
	for place: Dictionary in places:
		stand_down(place["city"])
	if places.size() < 2 and not places.any(func(place: Dictionary) -> bool: return (place["city"] as City).realm.has("dangers")):
		return false
	return see(places)

# The danger has passed, one way or another, and those who came start home.
static func stand_down(city: City) -> void:
	if city.defense.is_band_coming():
		return
	if bool(city.realm.get("beaten", false)):
		KeeperClaims.move_bond(city, -EconomyBalance.GUARD_ABANDONED_BOND)
		if Realm.is_held(city):
			tell(city, ["The town was beaten while your other towns kept their fighters home. It won't forget."])
	elif not get_guests(city).is_empty():
		var from: Array[String] = []
		for guest: Dictionary in get_guests(city):
			if not from.has(guest["from"]):
				from.append(guest["from"])
		KeeperClaims.move_bond(city, EconomyBalance.GUARD_CAME_BOND)
		for household: Household in city.households:
			city.social.adjust_trust(household, EconomyBalance.GUARD_CAME_TRUST, "your other towns stood with it")
		tell(city, ["Fighters from %s stood with the town. They are on their way home." % " and ".join(from)])
	# Those who sent them have heard by now (come_home).
	for part: String in ["guests", "fates", "held", "alone", "beaten"]:
		city.realm.erase(part)

# Those a town sent: on the road once the danger is over, then home, and what became of them.
static func come_home(city: City, places: Array[Dictionary]) -> void:
	var lent: Array = city.realm.get("lent", [])
	if lent.is_empty():
		return
	for one: Dictionary in lent:
		if int(one["back"]) >= 0:
			continue
		var there: Dictionary = find(places, one["to"])
		var town: City = there.get("city")
		if town != null and town.defense.is_band_coming():
			continue
		one["fate"] = "" if town == null else str((town.realm.get("fates", {}) as Dictionary).get(int(one["id"]), ""))
		one["won"] = town == null or bool(town.realm.get("held", true))
		one["back"] = city.construction.day + int(one["days"])
	var home: Array = lent.filter(func(one: Dictionary) -> bool: return int(one["back"]) >= 0 and city.construction.day >= int(one["back"]))
	if home.is_empty():
		return
	city.realm["lent"] = lent.filter(func(one: Dictionary) -> bool: return not home.has(one))
	var lines: Array = []
	for one: Dictionary in home:
		lines.append(welcome(city, one))
	tell(city, ["Your fighters are home from %s." % home[0]["name"]] + lines)
	city.update_worker_counts()

static func welcome(city: City, one: Dictionary) -> String:
	var household: Household = city.get_household_by_id(int(one["family"]))
	var fate: String = str(one.get("fate", ""))
	if fate != "killed":
		for good: String in one["gear"]:
			city.add_resource(good, 1, "home_from_war")
	if household == null:
		return "One has no home to come back to."
	WarWounds.call_home(household)
	var label: String = city.get_household_label(household.id)
	var town: String = one["name"]
	WarWounds.remember(city, household, bool(one.get("won", true)), fate, "those who marched on %s" % town)
	MilitarySkill.learn_fighting(city, household, one["role"])
	if fate == "killed":
		city.social.adjust_trust(household, -EconomyBalance.GUARD_LOST_TRUST, "it lost one of its own defending another town")
		KeeperClaims.move_bond(city, -EconomyBalance.GUARD_LOST_BOND)
		WarWounds.kill(city, household, bool(one["grown_child"]), "killed defending %s" % town)
		return "%s lost %s there." % [label, WarWounds.name_fighter(bool(one["grown_child"]))]
	if fate == "light" or fate == "severe":
		household.wounds.append({"days": EconomyBalance.WOUND_SEVERE_DAYS if fate == "severe" else EconomyBalance.WOUND_LIGHT_DAYS, "severe": fate == "severe", "grown_child": bool(one["grown_child"])})
		city.defense.wounded += 1
	return "%s's fighter is %s." % [label, "badly hurt" if fate == "severe" else ("hurt" if fate == "light" else "sound")]

static func tell(city: City, lines: Array) -> void:
	city.realm["tale"] = {"until": city.construction.day + EconomyBalance.GUARD_TALE_DAYS, "lines": lines}

# What every town knows of the dangers to the others, and who could help. True when one is new.
static func see(places: Array[Dictionary]) -> bool:
	var fresh: bool = false
	var dangers: Dictionary = {}
	for place: Dictionary in places:
		var town: City = place["city"]
		if not is_on(town) or not town.defense.is_band_coming():
			continue
		var key: String = SisterTowns.get_key(town)
		for from: Dictionary in places:
			if from["city"] == town:
				continue
			var city: City = from["city"]
			var sent: int = (city.realm.get("lent", []) as Array).filter(func(one: Dictionary) -> bool: return one["to"] == key and int(one["back"]) < 0).size()
			var bar: String = "" if sent > 0 else get_bar(from, place)
			var danger: Dictionary = {"to": key, "name": town.name, "from": SisterTowns.get_key(city), "from_name": city.name, "strength": town.defense.raid_strength, "kind": town.defense.get_kind(), "in_days": town.defense.raid_day - town.construction.day, "days": SisterTowns.get_days(from, place), "sent": sent, "men": sent if sent > 0 or bar != "" else TownMarch.choose(city, COMPANY).size(), "bar": bar}
			for hears: City in [city, town]:
				var key_for: String = SisterTowns.get_key(hears)
				if not dangers.has(key_for):
					dangers[key_for] = []
				dangers[key_for].append(danger.duplicate())
			if sent > 0:
				town.realm.erase("alone")
			elif bar == "" and get_guests(town).is_empty():
				fresh = fresh or not town.realm.has("alone")
				town.realm["alone"] = true
	for place: Dictionary in places:
		var city: City = place["city"]
		var heard: Array = dangers.get(SisterTowns.get_key(city), [])
		if heard.is_empty():
			city.realm.erase("dangers")
		else:
			city.realm["dangers"] = heard
	return fresh

# --- For the player ----------------------------------------------------------------------------------------------------

static func describe_band(danger: Dictionary) -> String:
	return "%d soldiers are" % int(danger["strength"]) if danger["kind"] == TownFront.ARMY else "A band of %d is" % int(danger["strength"])

static func button(danger: Dictionary, text: String) -> Dictionary:
	return {"text": text, "action": {"action": "realm_guard", "from": danger["from"], "to": danger["to"]}}

# In the threatened town, beneath what its band's card says: who can come, and who has been sent.
static func add_help(city: City, lines: Array, buttons: Array) -> void:
	var key: String = SisterTowns.get_key(city)
	for danger: Dictionary in city.realm.get("dangers", []):
		if danger["to"] != key:
			continue
		if int(danger["sent"]) > 0:
			lines.append("%d from %s stand with the town." % [int(danger["sent"]), danger["from_name"]])
		elif danger["bar"] != "":
			lines.append("%s can't help: %s" % [danger["from_name"], danger["bar"]])
		else:
			lines.append("%s could send %d, %s away. They would leave their work there, and some may not go home." % [danger["from_name"], int(danger["men"]), TownPetitions.plural(int(danger["days"]), "day", "days")])
			buttons.append(button(danger, "Send for %d from %s" % [int(danger["men"]), danger["from_name"]]))

# For the first page (SidebarOverviewPage.get_attention): another town is in danger, or word of those who went.
static func get_warnings(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	var key: String = SisterTowns.get_key(city)
	for danger: Dictionary in city.realm.get("dangers", []):
		if danger["to"] == key:
			continue
		var lines: Array = ["%s on the road to %s, there in %s." % [describe_band(danger), danger["name"], TownPetitions.plural(maxi(0, int(danger["in_days"])), "day", "days")]]
		var buttons: Array = []
		if int(danger["sent"]) > 0:
			lines.append("%d of ours have gone to stand with it." % int(danger["sent"]))
		elif danger["bar"] != "":
			lines.append("No one from here can go. %s" % danger["bar"])
		else:
			lines.append("%d from here could go, %s on the road. Their families lose their work until they are home, and some may be hurt or killed. If the town is beaten and no one came, it will remember." % [int(danger["men"]), TownPetitions.plural(int(danger["days"]), "day", "days")])
			buttons.append(button(danger, "Send %d to %s" % [int(danger["men"]), danger["name"]]))
		cards.append({"priority": 91 if not buttons.is_empty() else 60, "title": "%s is in danger" % danger["name"], "lines": lines, "buttons": buttons})
	var tale: Dictionary = city.realm.get("tale", {})
	if not tale.is_empty() and city.construction.day <= int(tale["until"]):
		cards.append({"priority": 42, "title": "Standing together", "lines": tale["lines"], "buttons": []})
	return cards
