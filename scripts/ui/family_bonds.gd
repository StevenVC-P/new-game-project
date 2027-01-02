class_name FamilyBonds
extends RefCounted

# A family's page as the player meets it (docs/FAMILIES_IN_PLAY.md): what it thinks of them, whom it is close to or at odds
# with, by face, what it says to each kind of work, and what can be done for it. The rules are FamilyFavours' and NextDoor's;
# the map draws get_lines and get_beside_lines (TownOverlayLayer.draw_bonds).

const SHOWN: int = 4
const BELIEFS_SHOWN: int = 4
const TEMPERS_SHOWN: int = 2
const ASKS_SHOWN: int = 3
const REFUSALS_SHOWN: int = 2
# By trust, -3 to 3.
const REGARD: Array[String] = ["Will not hear you", "Distrusts you", "Wary of you", "Undecided about you", "Leans your way", "Trusts you", "Would follow you"]
const WORDS: Dictionary = {"kin": "kin", "friend": "friend", "cooperation": "friendly", "obligation": "friendly", "acquaintance": "knows them", "rival": "at odds", "feud": "a feud"}

# A tie keeps the last things that touched it, kind and unkind together: an uneasy one was put down to "we helped them build".
const COLD: Array[String] = ["never paid", "took ", "The feud", "The quarrel", "makes a quarrel", "was given the ground", "made to feel it", "above us", "over us", "kept its larder", "would not", "does not return", "tramples", "wanted the land", "uneasy neighbours", "ended our trade", "plays favourites", "put us out", "They ate from", "what "]

static func is_cold(reason: String) -> bool:
	return COLD.any(func(words: String) -> bool: return reason.contains(words))

static func get_regard_block(city: City, household: Household) -> Dictionary:
	return {"kind": "regard", "level": clampf(household.trust + household.trust_progress, -3.0, 3.0), "word": REGARD[clampi(household.trust, -3, 3) + 3], "items": FamilyFavours.get_trust_reasons(city, household)}

# What it holds to most firmly, and what is most marked in its temper, a word or two each: what decides who it gets on with.
static func get_ways_block(household: Household) -> Dictionary:
	var held: Array = HouseholdCharacter.get_held_values(household).filter(func(value_id: String) -> bool: return CultureValues.get_category_of(value_id) != "" and HouseholdCharacter.get_strength(household, value_id) >= 2)
	held.sort_custom(func(a: String, b: String) -> bool: return HouseholdCharacter.get_strength(household, a) > HouseholdCharacter.get_strength(household, b) or (HouseholdCharacter.get_strength(household, a) == HouseholdCharacter.get_strength(household, b) and a < b))
	var items: Array = held.slice(0, BELIEFS_SHOWN).map(func(value_id: String) -> Dictionary: return {"text": HouseholdCharacter.get_value_name(value_id), "strong": HouseholdCharacter.get_strength(household, value_id) >= 3})
	var axes: Array = HouseholdCharacter.AXES.filter(func(axis: String) -> bool: return absi(HouseholdCharacter.get_axis(household, axis)) >= 2)
	for axis: String in axes.slice(0, TEMPERS_SHOWN):
		items.append({"text": HouseholdCharacter.describe_axis(axis, HouseholdCharacter.get_axis(household, axis)).capitalize(), "strong": false})
	return {"kind": "chips", "items": items}

# Those it feels most for or against: [{"household", "good", "word", "why"}], with the worst among them where there is one.
static func get_bonds(city: City, household: Household) -> Array:
	var bonds: Array = []
	for tie: Dictionary in household.ties:
		var other: Household = city.get_household_by_id(int(tie["with"]))
		var feels: int = int(tie["disposition"])
		if other == null or (feels == 0 and str(tie["kind"]) != "kin"):
			continue
		var reasons: Array = (tie["reasons"] as Array).filter(func(reason: String) -> bool: return reason != "kin" and is_cold(reason) == (feels < 0))
		var why: String = str(reasons.back()) if not reasons.is_empty() else ""
		bonds.append({"household": other.id, "good": feels >= 0, "strength": absi(feels), "word": "uneasy" if feels < 0 and not str(tie["kind"]) in ["rival", "feud"] else str(WORDS.get(tie["kind"], "knows them")), "why": why})
	# A feeling can run one way: who likes this family, or holds something against it, that it has no feeling for itself.
	for other: Household in city.households:
		if other == household or bonds.any(func(bond: Dictionary) -> bool: return int(bond["household"]) == other.id):
			continue
		for tie: Dictionary in other.ties:
			if int(tie["with"]) == household.id and int(tie["disposition"]) != 0:
				bonds.append({"household": other.id, "good": int(tie["disposition"]) > 0, "strength": absi(int(tie["disposition"])), "word": "likes them" if int(tie["disposition"]) > 0 else "has it in for them", "why": ""})
	bonds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["strength"]) > int(b["strength"]) or (int(a["strength"]) == int(b["strength"]) and int(a["household"]) < int(b["household"])))
	var shown: Array = bonds.slice(0, SHOWN)
	if bonds.size() > SHOWN and shown.all(func(bond: Dictionary) -> bool: return bond["good"]):
		var against: Array = bonds.filter(func(bond: Dictionary) -> bool: return not bond["good"])
		if not against.is_empty():
			shown[SHOWN - 1] = against[0]
	return shown

static func get_bond_blocks(city: City, household: Household) -> Array:
	var bonds: Array = get_bonds(city, household)
	if bonds.is_empty():
		return [{"kind": "heading", "text": "Close to, or at odds with"}, {"kind": "text", "text": "No one yet. Living side by side, helping and quarrelling will see to it.", "muted": true}]
	var items: Array = bonds.map(func(bond: Dictionary) -> Dictionary:
		var other: Household = city.get_household_by_id(int(bond["household"]))
		return {"face": FamilyFaces.get_town_face(city, other), "name": city.get_household_label(other.id), "word": bond["word"], "good": bond["good"], "action": {"action": "focus_household", "household": other.id}})
	var blocks: Array = [{"kind": "heading", "text": "Close to, or at odds with"}, {"kind": "bonds", "items": items}]
	# What lies behind the strongest feeling each way.
	for good: bool in [true, false]:
		for bond: Dictionary in bonds:
			if bool(bond["good"]) == good and str(bond["why"]) != "":
				blocks.append({"kind": "text", "text": "%s: %s." % [city.get_household_label(int(bond["household"])), bond["why"]], "muted": true})
				break
	var watchers: String = FamilyFavours.describe_watchers(city, household)
	if watchers != "":
		blocks.append({"kind": "text", "text": "Do well by them, and " + watchers})
	return blocks

# --- Asking -------------------------------------------------------------------------------------------------------------

static func get_ask_blocks(city: City, household: Household) -> Array:
	if not Bargains.is_on(city):
		return []
	var not_now: String = FamilyFavours.get_why_not_asked(city, household)
	if not_now != "":
		return [{"kind": "heading", "text": "Ask them to work at"}, {"kind": "text", "text": not_now, "muted": true}]
	var would: Array = []
	var wont: Array = []
	var whys: Dictionary = {}
	for offer: Dictionary in FamilyFavours.get_asks(city, household):
		if str(offer["says"]) == Bargains.NEVER:
			wont.append(get_ask_fact(city, household, offer))
			whys[offer["why"]] = true
		else:
			would.append(get_ask_fact(city, household, offer))
	# One reason against everything is said once.
	if would.is_empty() and wont.size() > 1 and whys.size() == 1:
		return [{"kind": "heading", "text": "Ask them to work at"}, {"kind": "text", "text": "They stay at what they do: %s." % whys.keys()[0], "muted": true}]
	var facts: Array = would.slice(0, ASKS_SHOWN) + wont.slice(0, REFUSALS_SHOWN)
	# A no has its reason, or it reads as being ignored.
	if facts.is_empty():
		return [{"kind": "heading", "text": "Ask them to work at"}, {"kind": "text", "text": FamilyFavours.get_why_none(city, household), "muted": true}]
	return [{"kind": "heading", "text": "Ask them to work at"}, {"kind": "facts", "items": facts}]

# The family's answer, standing there before it is asked.
static func get_ask_fact(city: City, household: Household, offer: Dictionary) -> Dictionary:
	var good: String = offer["good"]
	var fact: Dictionary = {"icon": BuildStrip.GOOD_ICONS.get(good, "sack"), "label": GoodsNeedBucketHelper.get_good_display_name(good)}
	var act: Dictionary = {"action": FamilyFavours.ACTION, "do": "ask", "household": household.id, "good": good}
	match str(offer["says"]):
		Bargains.ANYWAY:
			fact["value"] = "They mean to already"
			return fact
		Bargains.NEVER:
			fact["value"] = "No: %s" % offer["why"]
			return fact
		Bargains.FREE:
			fact["value"] = "Gladly, for the asking"
			fact["hint"] = "Ask"
		Bargains.SHARE:
			fact["value"] = "If they keep all they make for a year"
			fact["hint"] = "Agree"
		_:
			var pays: bool = Bargains.can_pay(city, offer)
			fact["value"] = "For %s" % Bargains.describe_goods(offer)
			fact["hint"] = "Pay" if pays else "Promise"
			if not pays and Bargains.is_word_doubted(city):
				fact["detail"] = "The store hasn't that, and no one takes your promise since you broke one."
				return fact
			if not pays:
				fact["detail"] = "The store has %d. You would have %d days to find the rest." % [TownLedger.get_community(city, offer["says"]), EconomyBalance.BARGAIN_PROMISE_DAYS]
	if str(offer["why"]) != "" and not fact.has("detail"):
		fact["detail"] = "Against it: %s" % offer["why"]
	fact["action"] = act
	return fact

# --- What can be done for them --------------------------------------------------------------------------------------------

static func get_favour_buttons(city: City, household: Household) -> Array:
	var buttons: Array = []
	if not FamilyFavours.is_on(city):
		return buttons
	if FamilyFavours.can_house(city, household):
		buttons.append({"text": "Build them a house", "detail": "You pick the ground, and they say what they think of it. " + FounderBuilds.describe_cost(city, FounderBuilds.HOME), "action": {"action": "house_for", "household": household.id}})
	var place: Dictionary = FamilyFavours.get_lent_place(city, household)
	if not place.is_empty() and household.ambition == FamilyAmbitions.OWN:
		var building: Building = FamilyInitiative.get_holding(city, household)
		var rate: float = TownCompact.get_rate(city, "food")
		buttons.append({"text": "Give them their %s" % FamilyInitiative.describe_type(building.type, false), "detail": "They have hoped for it. The town's part falls from %d in 100 to %d, for good." % [roundi(FounderBuilds.get_rate(city, building, rate) * 100.0), roundi(rate * 100.0)], "action": {"action": FamilyFavours.ACTION, "do": "give_place", "household": household.id}})
	if FamilyFavours.can_honour(city):
		buttons.append(get_honour_button(city, household))
	return buttons

static func get_honour_button(city: City, household: Household) -> Dictionary:
	var button: Dictionary = {"text": "Honour them", "action": {"action": FamilyFavours.ACTION, "do": "honour", "household": household.id}}
	var wait: int = FamilyFavours.get_days_to_honour(city)
	if wait > 0:
		button["detail"] = "One family a season. The next in %d day%s." % [wait, "" if wait == 1 else "s"]
		button["enabled"] = false
		return button
	var weighed: Dictionary = FamilyFavours.weigh_honour(city, household)
	if weighed.is_empty():
		button["detail"] = "They have done nothing yet that stands out."
		button["enabled"] = false
		return button
	button["text"] = "Honour them for %s" % FamilyFavours.HONOURED_FOR[weighed["category"]]
	var parts: Array[String] = ["Once a season."]
	parts.append("%d would call it deserved." % weighed["glad"].size() if not weighed["glad"].is_empty() else "No one else would call it deserved.")
	var mind: Array = weighed["mind"]
	if not mind.is_empty():
		parts.append("%s would mind%s%s." % [city.get_household_label(mind[0][0].id), ": " + str(mind[0][1]) if str(mind[0][1]) != "" else "", "; so would %d more" % (mind.size() - 1) if mind.size() > 1 else ""])
	button["detail"] = " ".join(parts)
	return button

# --- On the map -----------------------------------------------------------------------------------------------------------

# From its home to those of the families on its page: [{"from" (a family) or "tile", "to" (a family), "good"}].
static func get_lines(city: City, household: Household) -> Array:
	return get_bonds(city, household).map(func(bond: Dictionary) -> Dictionary: return {"from": household.id, "to": int(bond["household"]), "good": bond["good"]})

# From the ground under the pointer to the neighbours this family would, or wouldn't, get on with there.
static func get_beside_lines(city: City, household: Household, tile: Vector2i) -> Array:
	var lines: Array = []
	if not NextDoor.is_on(city):
		return lines
	for other: Household in NextDoor.get_beside(city, household, tile):
		var side: int = int(NextDoor.judge(city, household, other)["side"])
		if side != 0:
			lines.append({"from": -1, "tile": tile, "to": other.id, "to_tile": NextDoor.get_place(city, other), "good": side == NextDoor.GOOD})
	return lines
