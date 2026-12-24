class_name SidebarTradeCards
extends RefCounted

# The Trade page of a nation's town (NationCoin, NationTrade, CommunityLevers): its coin, the towns and
# what each has and lacks, offers that came in, the offer the player is making up, carts on the road, and
# the ways of bringing families' goods into the community's hands. Only the community's goods trade.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

static func build(context: Dictionary) -> Array:
	return get_blocks(context["city"])

static func get_blocks(city: City) -> Array:
	if not NationCoin.is_on(city):
		return []
	var blocks: Array = [SidebarCommunityPage.get_nation_card(city), get_policy_card(city)]
	if not (city.nation.get("coming", {}) as Dictionary).is_empty():
		blocks.append(get_coming_card(city))
	if city.trade.is_trader_here():
		blocks.append(SidebarOverviewPage.get_trader_card(city))
	if NationTrade.is_on(city):
		blocks.append_array(get_town_blocks(city))
	if TownCompact.is_set(city):
		blocks.append_array([{"kind": "heading", "text": "Raising goods to trade"}, {"kind": "text", "text": "The share of what families make is set on the Community page. These bring in more.", "muted": true}, get_raise_card(city), get_toll_card(city)])
	return blocks

static func get_town_blocks(city: City) -> Array:
	var blocks: Array = [{"kind": "heading", "text": "Trade with other towns"}, {"kind": "text", "text": "Only the community's goods can be traded.", "muted": true}]
	if str(city.nation.get("news", "")) != "":
		blocks.append({"kind": "text", "text": str(city.nation["news"]), "tone": SP.TONE_INFO})
	for offer: Dictionary in city.nation["offers"]:
		blocks.append(get_offer_card(city, offer))
	blocks.append(get_draft_card(city))
	for journey: Dictionary in city.nation["journeys"]:
		blocks.append({"kind": "text", "text": "On the road: %s from %s, in %d days." % [NationTrade.name_amount(city, journey["get"], int(journey["get_amount"])), get_town_name(city, int(journey["town"])), maxi(0, int(journey["arrives"]) - city.construction.day)], "muted": true})
	var towns: Array = []
	for town: Dictionary in NationTrade.get_towns(city):
		towns.append(get_town_card(city, town))
	blocks.append({"kind": "expander", "id": "nation_towns", "title": "Towns of the nation (%d)" % towns.size(), "blocks": towns})
	return blocks

# The nation's policies: read-only, the nation's to set (NationPolicy).
static func get_policy_card(city: City) -> Dictionary:
	var muted: Array = [str(NationPolicy.EVENT_LINES[city.nation.get("event", NationPolicy.PEACE)]), "The nation sets these and looks at them again each year."]
	return {"kind": "card", "title": "The nation's policies", "tag": "not yours to set", "lines": [str(NationPolicy.CHARACTER_NAMES[NationPolicy.get_character(city.nation)]) + "."] + NationPolicy.get_lines(NationPolicy.get_policy(city)), "muted": muted}

# What the nation has announced, also shown under Needs attention.
static func get_coming_card(city: City) -> Dictionary:
	var coming: Dictionary = city.nation["coming"]
	return {"kind": "card", "tone": SP.TONE_CAUTION, "title": "%s changes its policies" % city.nation["name"], "tag": "in %d days" % maxi(0, int(coming["day"]) - city.construction.day), "lines": NationPolicy.get_changes(NationPolicy.get_policy(city), coming["policy"]), "muted": [str(NationPolicy.EVENT_LINES[city.nation["event"]])]}

static func get_town_name(city: City, index: int) -> String:
	return str(NationTrade.get_towns(city)[index]["name"])

# An offer another town sent, also shown under Needs attention.
static func get_offer_card(city: City, offer: Dictionary) -> Dictionary:
	var town: Dictionary = NationTrade.get_towns(city)[int(offer["town"])]
	var held: int = TownLedger.get_community(city, offer["give"])
	var lines: Array = [
		"They ask for %s (the community holds %d)." % [NationTrade.name_amount(city, offer["give"], int(offer["give_amount"])), held],
		"They give %s." % NationTrade.name_amount(city, offer["get"], int(offer["get_amount"])),
	]
	var muted: Array = [get_worth_line(city, offer), "%d days there and back. The offer stands %d more days." % [2 * NationTrade.get_days(city, town), maxi(0, int(offer["until"]) - city.construction.day)]]
	return {"kind": "card", "tone": SP.TONE_INFO, "title": "%s offers a trade" % town["name"], "lines": lines, "muted": muted, "columns": 2, "buttons": [
		{"text": "Accept", "enabled": held >= int(offer["give_amount"]), "action": {"action": "nation_trade", "do": "accept", "offer": int(offer["id"])}},
		{"text": "Decline", "action": {"action": "nation_trade", "do": "decline", "offer": int(offer["id"])}},
	]}

# Both sides at this town's own prices, so the player can judge a deal at a glance.
static func get_worth_line(city: City, deal: Dictionary) -> String:
	return "At your prices: %d food's worth given, %d got." % [roundi(get_home_worth(city, deal["give"], int(deal["give_amount"]))), roundi(get_home_worth(city, deal["get"], int(deal["get_amount"])))]

static func get_home_worth(city: City, good: String, amount: int) -> float:
	return float(amount) * (NationCoin.get_value(city) if good == NationCoin.COIN else NationTrade.get_local_price(city, good))

static func get_draft_card(city: City) -> Dictionary:
	var draft: Dictionary = NationTrade.get_draft(city)
	var town: Dictionary = NationTrade.get_towns(city)[int(draft["town"])]
	var refusal: String = NationTrade.get_refusal(city)
	var lines: Array = [
		"To %s, %d days away." % [town["name"], NationTrade.get_days(city, town)],
		"Give %s (the community holds %d)." % [NationTrade.name_amount(city, draft["give"], int(draft["give_amount"])), TownLedger.get_community(city, draft["give"])],
		"Ask %s." % NationTrade.name_amount(city, draft["get"], int(draft["get_amount"])),
		"They would take it." if refusal == "" else refusal,
	]
	return {"kind": "card", "title": "Propose a trade", "tone": SP.TONE_GOOD if refusal == "" else SP.TONE_CAUTION, "lines": lines, "muted": [get_worth_line(city, draft)] + (["No road or river out: every journey takes twice as long."] if city.trade.get_link() == TownTrade.LINK_NONE else []), "columns": 2, "buttons": [
		step("Last town", "town", -1), step("Next town", "town", 1),
		step("Give: last good", "give", -1), step("Give: next good", "give", 1),
		step("Give less", "give_amount", -1), step("Give more", "give_amount", 1),
		step("Ask: last good", "get", -1), step("Ask: next good", "get", 1),
		step("Ask less", "get_amount", -1), step("Ask more", "get_amount", 1),
		step("Ask the most", "fair", 0),
		{"text": "Send the cart", "enabled": refusal == "", "action": {"action": "nation_trade", "do": "send"}},
	]}

static func step(text: String, part: String, steps: int) -> Dictionary:
	return {"text": text, "action": {"action": "nation_trade", "do": "draft", "part": part, "steps": steps}}

static func get_town_card(city: City, town: Dictionary) -> Dictionary:
	var by_lean: Dictionary = {NationTrade.PLENTY: [], NationTrade.SCARCE: []}
	for good: String in NationTrade.get_goods(city):
		var lean: String = NationTrade.get_lean(town, good)
		if by_lean.has(lean):
			(by_lean[lean] as Array).append(NationTrade.name_good(city, good))
	return {"kind": "card", "title": str(town["name"]), "tag": "%d days" % NationTrade.get_days(city, town), "lines": [
		"Plenty of: " + (", ".join(by_lean[NationTrade.PLENTY]) if not (by_lean[NationTrade.PLENTY] as Array).is_empty() else "nothing much"),
		"Short of: " + (", ".join(by_lean[NationTrade.SCARCE]) if not (by_lean[NationTrade.SCARCE] as Array).is_empty() else "nothing much"),
	]}

# --- Raising goods ------------------------------------------------------------------------------------

static func get_toll_card(city: City) -> Dictionary:
	var buttons: Array = []
	for rate: float in CommunityLevers.TOLLS:
		buttons.append({"text": "%d%%" % roundi(rate * 100.0) if rate > 0.0 else "None", "toggle": true, "active": is_equal_approx(CommunityLevers.get_toll(city), rate), "action": {"action": "community_lever", "do": "toll", "rate": rate}})
	return {"kind": "card", "title": "Market toll", "lines": ["The community's part of the coin families are paid."], "muted": ["Taken so far: %s. A high toll turns families to barter." % NationCoin.name_amount(city, int(city.nation.get("toll_taken", 0)))], "buttons": buttons, "columns": 2}

static func get_raise_card(city: City) -> Dictionary:
	var good: String = CommunityLevers.get_good(city)
	if good == "":
		return {"kind": "card", "title": "Buy or levy", "lines": ["Families have nothing to spare."]}
	var purchase: Dictionary = CommunityLevers.get_purchase(city, good)
	var levied: int = CommunityLevers.get_levy_units(city, good)
	var wait: int = CommunityLevers.get_levy_wait(city)
	var muted: Array = ["Families gladly sell. A levy pays nothing and costs their trust; once a season." if wait == 0 else "Another levy may be called in %d days." % wait]
	if str(city.nation.get("lever_news", "")) != "":
		muted.append(str(city.nation["lever_news"]))
	return {"kind": "card", "title": "Buy or levy", "lines": ["Families can spare %s." % NationTrade.name_amount(city, good, CommunityLevers.count(CommunityLevers.get_spare(city, good))), "Buying %d would cost %s." % [int(purchase["units"]), NationCoin.name_amount(city, int(purchase["coins"]))]], "muted": muted, "columns": 2, "buttons": [
		{"text": "Last good", "action": {"action": "community_lever", "do": "good", "steps": -1}},
		{"text": "Next good", "action": {"action": "community_lever", "do": "good", "steps": 1}},
		{"text": "Buy %d" % int(purchase["units"]), "enabled": int(purchase["units"]) > 0, "action": {"action": "community_lever", "do": "buy"}},
		{"text": "Levy %d" % levied, "enabled": levied > 0 and wait == 0, "action": {"action": "community_lever", "do": "levy"}},
	]}
