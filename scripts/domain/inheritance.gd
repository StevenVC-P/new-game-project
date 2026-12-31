class_name Inheritance
extends RefCounted

# What a family leaves (M4, 2026-12-26; numbers in EconomyBalance, Estates). When a home ends, what it had goes to the
# homes its children founded, by what that family believed:
#
# - Whole: one child takes all of it. The eldest, or the best off where the strongest carries the line, or the youngest
#   where the young come first. The fortune stays together, and the others may never forgive it.
# - Shared: every child has an equal part, and a workshop is held together. No quarrel, and no fortune.
#
# With no child here it goes to the town, as all of it did before. When children can't agree over something worth having
# they bring it to the player, whose answer moves the goods and is remembered: it may bring the town to ask for a law
# (TownLaws, "one_heir" and "equal_shares"), which then holds for every family whatever it believes.
#
# Quarrels wait in City.tenure["estates"]: [{"day", "name", "way", "first" (who took it, or would), "heirs" [ids],
# "goods" {good: what the first had of it, or each did}, "worth" (in food), "law"}].

const WHOLE: String = "whole"
const SHARED: String = "shared"

static func is_on(city: City) -> bool:
	return TownTenure.is_on(city) and not city.has_meta("no_inheritance")

static func get_quarrels(city: City) -> Array:
	return city.tenure.get("estates", [])

# The homes a family's children founded, eldest first.
static func get_heirs(city: City, gone: Household) -> Array[Household]:
	var heirs: Array[Household] = city.households.filter(func(h: Household) -> bool: return h != gone and h.is_child_of(gone.id))
	heirs.sort_custom(func(a: Household, b: Household) -> bool: return a.id < b.id)
	return heirs

static func get_leaning(household: Household) -> float:
	return TownTenure.get_lean(household, EconomyBalance.ESTATE_LEANS)

static func get_law(city: City) -> String:
	if TownLaws.has_law(city, "one_heir"):
		return WHOLE
	return SHARED if TownLaws.has_law(city, "equal_shares") else ""

static func choose_first(gone: Household, heirs: Array[Household]) -> Household:
	if HouseholdCharacter.get_strength(gone, "youth_ascendant") > 0:
		return heirs.back()
	if HouseholdCharacter.get_strength(gone, "strongest_line") <= 0:
		return heirs[0]
	var best: Household = heirs[0]
	for heir: Household in heirs:
		if heir.ladder_rung > best.ladder_rung or heir.ladder_rung == best.ladder_rung and heir.larder > best.larder + 1.0:
			best = heir
	return best

# --- A home ends --------------------------------------------------------------------------------------------

# Called while the family is still counted, before its house and work are freed.
static func pass_estate(city: City, gone: Household) -> void:
	if not is_on(city):
		return
	FamilyDebts.settle_estate(city, gone)
	var heirs: Array[Household] = get_heirs(city, gone)
	if heirs.is_empty():
		# What the home had laid in is the town's, with its share of the stores.
		city.add_resource("food", floori(gone.larder), "left with no heir")
		gone.larder = 0.0
		return
	var law: String = get_law(city)
	var way: String = law if law != "" else (WHOLE if get_leaning(gone) > 0.0 else SHARED)
	var first: Household = choose_first(gone, heirs)
	var goods: Dictionary = {}
	var takers: Array[Household] = heirs
	if way == WHOLE:
		takers = [first] as Array[Household]
	goods["larder"] = gone.larder / takers.size()
	for good: String in gone.stores_share.keys():
		var held: int = TownLedger.get_share(gone, good)
		if held <= 0:
			continue
		TownLedger.set_share(gone, good, 0)
		goods[good] = held / takers.size()
		for taker: Household in takers:
			TownLedger.set_share(taker, good, TownLedger.get_share(taker, good) + int(goods[good]))
		TownLedger.set_share(first, good, TownLedger.get_share(first, good) + held % takers.size())
	for taker: Household in takers:
		taker.larder += float(goods["larder"])
	gone.larder = 0.0
	pass_workshops(city, gone, first, takers)
	var name: String = FamilyNames.get_full(city, gone)
	for taker: Household in takers:
		city.social.note(taker, "Came into all that %s left" % name if way == WHOLE else "Had its share of what %s left" % name)
	if heirs.size() < 2:
		return
	var worth: float = get_worth(goods) * takers.size()
	var sore: Array[Household] = get_sore(way, first, heirs)
	for heir: Household in sore:
		for other: Household in heirs:
			if other != heir and (way == SHARED or other == first):
				HouseholdMemory.touch_tie(city, heir, other, -1, "what %s left" % name)
		city.social.note(heir, "Had nothing of what %s left" % name if way == WHOLE else "Thinks what %s left should have stayed whole" % name)
	if sore.is_empty() or worth < EconomyBalance.ESTATE_QUARREL_WORTH:
		return
	if not city.tenure.has("estates"):
		city.tenure["estates"] = []
	get_quarrels(city).append({"day": city.construction.day, "name": name, "way": way, "first": first.id, "heirs": heirs.map(func(h: Household) -> int: return h.id), "goods": goods, "worth": worth, "law": law != ""})

static func pass_workshops(city: City, gone: Household, first: Household, takers: Array[Household]) -> void:
	for building: Building in city.buildings:
		var owners: Array = TownTenure.get_owners(city, building)
		var at: int = owners.find(gone.id)
		if at < 0:
			continue
		owners.remove_at(at)
		for taker: Household in [first] + takers:
			if not owners.has(taker.id) and owners.size() < EconomyBalance.ESTATE_PARTNERS:
				owners.append(taker.id)
				city.social.note(taker, "Inherited the family's part in the %s" % TownTenure.name_shop(building))

static func get_worth(goods: Dictionary) -> float:
	var worth: float = 0.0
	for good: String in goods:
		worth += float(goods[good]) * (1.0 if good == "larder" else TownCompact.get_value(good) / maxf(0.01, TownCompact.get_value("food")))
	return worth

# Who takes it ill: those passed over who don't hold with it, or the one who would have had it all and thinks it right.
static func get_sore(way: String, first: Household, heirs: Array[Household]) -> Array[Household]:
	if way == WHOLE:
		return heirs.filter(func(h: Household) -> bool: return h != first and get_leaning(h) <= EconomyBalance.ESTATE_ACCEPTS)
	return heirs.filter(func(h: Household) -> bool: return h == first and get_leaning(h) > EconomyBalance.ESTATE_ACCEPTS)

# --- The player's judgement ------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	for quarrel: Dictionary in get_quarrels(city).duplicate():
		if get_living(city, quarrel).size() < 2 or city.get_household_by_id(int(quarrel["first"])) == null:
			get_quarrels(city).erase(quarrel)
		elif city.construction.day - int(quarrel["day"]) >= EconomyBalance.ESTATE_WAIT_DAYS:
			settle(city, quarrel, "")

static func get_living(city: City, quarrel: Dictionary) -> Array[Household]:
	return city.households.filter(func(h: Household) -> bool: return (quarrel["heirs"] as Array).has(h.id))

# `to`: "stand" (as it was left), "turn" (the other way), "" when nobody answered.
static func settle(city: City, quarrel: Dictionary, to: String) -> void:
	get_quarrels(city).erase(quarrel)
	var heirs: Array[Household] = get_living(city, quarrel)
	var first: Household = city.get_household_by_id(int(quarrel["first"]))
	if first == null or heirs.size() < 2:
		return
	var sore: Array[Household] = get_sore(str(quarrel["way"]), first, heirs)
	if to == "turn":
		turn(city, quarrel, first, heirs)
	for heir: Household in heirs:
		var was_sore: bool = sore.has(heir)
		if to == "turn":
			# The passed over are righted and the one who had it is not, or the other way about.
			var gains: bool = (heir != first) == (str(quarrel["way"]) == WHOLE)
			city.social.adjust_trust(heir, EconomyBalance.ESTATE_TRUST if gains else -EconomyBalance.ESTATE_TRUST, "how an inheritance was judged")
			if was_sore:
				for other: Household in heirs:
					if other != heir and (heir == first or other == first):
						HouseholdMemory.touch_tie(city, heir, other, 1, "it was put right")
		elif was_sore:
			city.social.adjust_trust(heir, -EconomyBalance.ESTATE_TRUST * (1.0 if to == "stand" else 0.5), "how an inheritance was judged" if to == "stand" else "an inheritance no one would judge")
	if to == "turn" and bool(quarrel["law"]):
		TownLaws.feel_as(city, {"lawful": 0.5, "honor_bound": 0.3, "expedient": -0.2}, -EconomyBalance.ESTATE_TRUST, "a judgement against the town's own law")
	if to != "":
		city.settlement.record("estate_%d" % city.construction.day, "The children of %s could not agree over what was left, and the town %s" % [quarrel["name"], "let it stand" if to == "stand" else ("had it shared out" if str(quarrel["way"]) == WHOLE else "gave it whole to one")])
	TownLaws.remember(city, "estate", "the quarrel over what %s left" % quarrel["name"])

# Only what is still there can change hands.
static func turn(city: City, quarrel: Dictionary, first: Household, heirs: Array[Household]) -> void:
	for good: String in quarrel["goods"]:
		var amount: float = float(quarrel["goods"][good])
		for heir: Household in heirs:
			if heir == first:
				continue
			var from: Household = first if str(quarrel["way"]) == WHOLE else heir
			var to: Household = heir if from == first else first
			var part: float = amount / heirs.size() if from == first else amount
			if good == "larder":
				part = minf(part, from.larder)
				from.larder -= part
				to.larder += part
				continue
			var moved: int = mini(floori(part), TownLedger.get_share(from, good))
			TownLedger.set_share(from, good, TownLedger.get_share(from, good) - moved)
			TownLedger.set_share(to, good, TownLedger.get_share(to, good) + moved)

static func act(city: City, option: Dictionary) -> void:
	for quarrel: Dictionary in get_quarrels(city):
		if str(quarrel["name"]) == str(option.get("name", "")) and int(quarrel["day"]) == int(option.get("day", -1)):
			settle(city, quarrel, str(option.get("to", "stand")))
			return

static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for quarrel: Dictionary in get_quarrels(city):
		var heirs: Array[Household] = get_living(city, quarrel)
		var first: Household = city.get_household_by_id(int(quarrel["first"]))
		if first == null or heirs.size() < 2:
			continue
		var whole: bool = str(quarrel["way"]) == WHOLE
		var taker: String = FamilyNames.get_full(city, first)
		var sore: Array[Household] = get_sore(str(quarrel["way"]), first, heirs)
		var lines: Array = ["%d homes of their children live here, and what was left is worth %d food." % [heirs.size(), roundi(float(quarrel["worth"]))]]
		lines.append(("%s took all of it, as the family held right. %s." % [taker, TownHalls.capitalize(TownPetitions.plural(sore.size(), "other thinks it wrong", "others think it wrong"))]) if whole else "Each had an equal share. %s holds that a home should pass whole to one." % taker)
		if bool(quarrel["law"]):
			lines.append("It was done by the town's own law. To judge against it would trouble those who keep to laws.")
		lines.append("Shared, no one is left with nothing and no fortune lasts. Kept whole, one home grows strong and the others begin again.")
		var day: Dictionary = {"action": "tenure", "do": "estate", "name": quarrel["name"], "day": quarrel["day"]}
		# What settle() does to each, said beforehand.
		var gainers: int = heirs.size() - 1 if whole else 1
		var losers: int = heirs.size() - gainers
		var turned: String = "%s you more, %s less." % [TownPetitions.plural(gainers, "home trusts", "homes trust"), TownPetitions.plural(losers, "home", "homes")]
		var stood: String = "%s you less." % TownPetitions.plural(sore.size(), "home trusts", "homes trust") if not sore.is_empty() else "Nobody holds it against you."
		lines.append("Unanswered in %s, it stands, and the sore trust you half as much less." % TownPetitions.plural(maxi(1, EconomyBalance.ESTATE_WAIT_DAYS - city.construction.day + int(quarrel["day"])), "day", "days"))
		cards.append({"title": "The children of %s quarrel over what was left" % quarrel["name"], "lines": lines, "buttons": [
			{"text": "Share it out" if whole else "Give it whole to %s" % taker, "detail": turned, "action": day.merged({"to": "turn"})},
			{"text": "Let it stand", "detail": stood, "action": day.merged({"to": "stand"})}]})
	return cards
