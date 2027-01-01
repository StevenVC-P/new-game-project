class_name SidebarTradeCards
extends RefCounted

# The Trade page of a nation's town (NationCoin, NationTrade, CommunityLevers): its coin, the towns and
# what each has and lacks, offers that came in, the offer the player is making up, carts on the road, and
# the ways of bringing families' goods into the community's hands. Only the community's goods trade.

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

static func build(context: Dictionary) -> Array:
	var sells: Dictionary = TownExports.get_card(context["city"])
	return [SidebarPurpose.get_block(context["city"], "trade")] + ([] if sells.is_empty() else [sells]) + get_blocks(context["city"])

static func get_blocks(city: City) -> Array:
	if not NationCoin.is_on(city):
		return SisterTowns.get_blocks(city) + WagonTrain.get_blocks(city) + TownOrders.get_blocks(city) + TownMasters.get_blocks(city)
	var free: bool = FreeCoin.is_on(city)
	var blocks: Array = SisterTowns.get_blocks(city)
	if free and not GrowingMenus.is_open(city, GrowingMenus.MONEY):
		pass
	elif free:
		blocks.append(FreeCoin.get_card(city))
		if FreeCoin.is_struck_here(city):
			blocks.append_array([FreeCoin.get_striking_card(city), NationMint.get_card(city)])
	else:
		blocks += [SidebarCommunityPage.get_nation_card(city), get_policy_card(city)] + ([NationMint.get_card(city)] if OwnNation.is_ruled(city) else [])
	if not (city.nation.get("coming", {}) as Dictionary).is_empty():
		blocks.append(get_coming_card(city))
	if TownCredit.is_on(city):
		blocks.append(TownCredit.get_card(city))
	if city.trade.is_trader_here():
		blocks.append(SidebarOverviewPage.get_trader_card(city))
	blocks.append_array(WagonTrain.get_blocks(city))
	blocks.append_array(TownOrders.get_blocks(city))
	blocks.append_array(TownMasters.get_blocks(city))
	if NationTrade.is_on(city):
		blocks.append_array(get_town_blocks(city))
	if not ForeignCoin.get_nations(city).is_empty():
		blocks.append_array(get_money_blocks(city))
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
	var abroad: Array = []
	for town: Dictionary in NationTrade.get_towns(city):
		(abroad if NationTrade.is_abroad(town) else towns).append(get_town_card(city, town))
	blocks.append({"kind": "expander", "id": "nation_towns", "title": ("Towns that use the same coin (%d)" if FreeCoin.is_on(city) else "Towns of the nation (%d)") % towns.size(), "blocks": towns})
	if not abroad.is_empty():
		blocks.append({"kind": "expander", "id": "towns_abroad", "title": "Towns abroad (%d)" % abroad.size(), "blocks": abroad})
	return blocks

# --- Foreign money --------------------------------------------------------------------------------------

# Each neighbour's coin: its rate here, who wants and holds it, and where it is dear and cheap; and the
# community's changing table (ForeignCoin).
static func get_money_blocks(city: City) -> Array:
	var blocks: Array = [{"kind": "heading", "text": "Other coins" if FreeCoin.is_on(city) else "Foreign money"}, {"kind": "text", "text": NationPolicy.describe_part("foreign", NationPolicy.get_policy(city)), "muted": true}]
	if str(city.nation.get("money_news", "")) != "":
		blocks.append({"kind": "text", "text": str(city.nation["money_news"]), "tone": SP.TONE_INFO})
	for nation: Dictionary in ForeignCoin.get_nations(city):
		blocks.append(get_money_card(city, nation))
	blocks.append(get_table_card(city))
	return blocks

static func get_money_card(city: City, nation: Dictionary) -> Dictionary:
	var good: String = nation["good"]
	var policy: Dictionary = nation["policy"]
	var dear: Dictionary = {}
	var cheap: Dictionary = {}
	for town: Dictionary in NationTrade.get_towns(city):
		# Only towns that would take it, for the dearest; and only where it could be brought from, for the cheapest.
		var rate: float = ForeignCoin.get_rate_in(city, town, good)
		if NationTrade.get_ban(city, town, good, NationCoin.COIN) == "" and (dear.is_empty() or rate > float(dear["rate"])):
			dear = {"name": town["name"], "rate": rate}
		if NationTrade.get_ban(city, town, NationCoin.COIN, good) == "" and (cheap.is_empty() or rate < float(cheap["rate"])):
			cheap = {"name": town["name"], "rate": rate}
	var lines: Array = ["Families hold %d and want %d; the community holds %d." % [int(nation["held"]), int(nation["wanted"]), TownLedger.get_community(city, good)]]
	if not dear.is_empty():
		lines.append("Fetches most in %s: %s." % [dear["name"], name_rate(dear["rate"])])
	if not cheap.is_empty():
		lines.append("Cheapest in %s: %s." % [cheap["name"], name_rate(cheap["rate"])])
	var struck: String = {"scarce": "little struck", "steady": "steadily struck", "plentiful": "much struck"}[policy["mint"]]
	return {"kind": "card", "title": str(nation["many"]), "tag": name_rate(ForeignCoin.get_rate(city, good)) + " here", "lines": lines, "muted": ["%s, %s, %s. %s" % [str(nation["metal"]).capitalize(), "light" if policy["weight"] == "light" else "full weight", struck, {"peace": "At peace.", "war": "At war.", "poor_harvest": "Its harvests failed.", "good_years": "Its trade is thriving."}[nation["event"]]]]}

# One foreign coin in the nation's own.
static func name_rate(rate: float) -> String:
	return "1 = %s" % String.num(rate, 2)

static func get_table_card(city: City) -> Dictionary:
	var buttons: Array = []
	for margin: float in ForeignCoin.MARGINS:
		buttons.append({"text": "%d%%" % roundi(margin * 100.0) if margin > 0.0 else "Closed", "toggle": true, "active": is_equal_approx(ForeignCoin.get_margin(city), margin), "action": {"action": "community_lever", "do": "table", "margin": margin}})
	var muted: Array = ["It uses up to half the community's coin each market day. A wide margin earns more on each coin and finds fewer takers."]
	if ForeignCoin.get_margin(city) > 0.0 and str(city.nation.get("table_news", "")) != "":
		muted.append(str(city.nation["table_news"]))
	var barred: bool = ForeignCoin.get_law(city) == ForeignCoin.BARRED
	return {"kind": "card", "title": "The changing table", "lines": ["The nation bars foreign coin: the table stays shut." if barred else "The community buys and sells families' foreign coin, for a margin."], "muted": muted, "buttons": buttons, "columns": 2}

# The nation's policies: read-only, the nation's to set (NationPolicy).
static func get_policy_card(city: City) -> Dictionary:
	if OwnNation.is_seat(city):
		return OwnNation.get_law_card(city)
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
	var feeling: String = PeopleWants.describe(city, town, offer["give"])
	if feeling != "":
		lines.append(feeling)
	var wake: String = TradeWake.foretell(city, town, offer["give"], int(offer["give_amount"]))
	if wake != "":
		lines.append(wake)
	var muted: Array = [get_worth_line(city, offer), "%d days there and back. The offer stands %d more days." % [2 * NationTrade.get_days(city, town), maxi(0, int(offer["until"]) - city.construction.day)]]
	return {"kind": "card", "tone": SP.TONE_INFO, "title": "%s offers a trade" % town["name"], "lines": lines, "muted": muted, "columns": 2, "buttons": [
		{"text": "Accept", "enabled": held >= int(offer["give_amount"]), "action": {"action": "nation_trade", "do": "accept", "offer": int(offer["id"])}},
		{"text": "Decline", "detail": "Costs nothing.", "action": {"action": "nation_trade", "do": "decline", "offer": int(offer["id"])}},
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
		"%s away. The community holds %s." % [TownPetitions.plural(NationTrade.get_days(city, town), "day", "days"), NationTrade.name_amount(city, draft["give"], TownLedger.get_community(city, draft["give"]))],
		"They would take it." if refusal == "" else refusal,
	]
	for line: String in [PeopleWants.describe(city, town, draft["give"]), PeopleWants.describe_best(city, draft["give"])]:
		if line != "":
			lines.append(line)
	var wake: String = TradeWake.foretell(city, town, draft["give"], int(draft["give_amount"]))
	if wake != "":
		lines.append(wake)
	return {"kind": "card", "title": "Propose a trade", "tone": SP.TONE_GOOD if refusal == "" else SP.TONE_CAUTION, "lines": lines, "muted": [get_worth_line(city, draft)] + (["No road or river out: every journey takes twice as long."] if city.trade.get_link() == TownTrade.LINK_NONE else []), "columns": 2, "steppers": [
		stepper("With", str(town["name"]), "town", true),
		stepper("Give", NationTrade.name_good(city, draft["give"]), "give", true), stepper("How much", str(int(draft["give_amount"])), "give_amount"),
		stepper("Ask for", NationTrade.name_good(city, draft["get"]), "get", true), stepper("How much", str(int(draft["get_amount"])), "get_amount"),
	], "buttons": [
		{"text": "Ask the most they would give", "action": step("fair", 0)},
		{"text": "Send the cart", "enabled": refusal == "", "action": {"action": "nation_trade", "do": "send"}},
	]}

static func step(part: String, steps: int) -> Dictionary:
	return {"action": "nation_trade", "do": "draft", "part": part, "steps": steps}

static func stepper(label: String, value: String, part: String, choice: bool = false) -> Dictionary:
	return {"label": label, "value": value, "choice": choice, "less": step(part, -1), "more": step(part, 1)}

static func get_town_card(city: City, town: Dictionary) -> Dictionary:
	var by_lean: Dictionary = {NationTrade.PLENTY: [], NationTrade.SCARCE: []}
	for good: String in NationTrade.get_goods(city):
		var lean: String = NationTrade.get_lean(town, good)
		if by_lean.has(lean):
			(by_lean[lean] as Array).append(NationTrade.name_good(city, good))
	var lines: Array = [TradeLands.describe(town).capitalize() + "."] if town.has("land") and not (town["land"] as Array).is_empty() else []
	if FreeCoin.is_issuers(town):
		lines.append("Of %s, whose coin you use. Its duty: %d%%." % [FreeCoin.get_issuer(city)["name"], roundi(NationTrade.get_duty(city, town) * 100.0)])
	if NationTrade.is_abroad(town):
		var nation: Dictionary = ForeignCoin.get_nation(city, town["coin"])
		lines.append("Of %s. Its duty and ours: %d%%." % [nation["name"], roundi(NationTrade.get_duty(city, town) * 100.0)])
		lines.append(NationPolicy.describe_part("foreign", nation["policy"]))
	return {"kind": "card", "title": str(town["name"]), "tag": "%d days" % NationTrade.get_days(city, town), "lines": lines + [
		"Plenty of: " + (", ".join(by_lean[NationTrade.PLENTY]) if not (by_lean[NationTrade.PLENTY] as Array).is_empty() else "nothing much"),
		"Short of: " + (", ".join(by_lean[NationTrade.SCARCE]) if not (by_lean[NationTrade.SCARCE] as Array).is_empty() else "nothing much"),
	] + PeopleWants.get_lines(city, town) + FarLand.get_lines(town.get("far", {})) + TradeWake.get_lines(city, town)}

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
	return {"kind": "card", "title": "Buy or levy", "lines": ["Families can spare %s." % NationTrade.name_amount(city, good, CommunityLevers.count(CommunityLevers.get_spare(city, good))), "Buying %d would cost %s." % [int(purchase["units"]), NationCoin.name_amount(city, int(purchase["coins"]))]], "muted": muted, "columns": 2, "steppers": [{"label": "Good", "value": GoodsNeedBucketHelper.get_good_display_name(good), "choice": true, "less": {"action": "community_lever", "do": "good", "steps": -1}, "more": {"action": "community_lever", "do": "good", "steps": 1}}], "buttons": [
		{"text": "Buy %d" % int(purchase["units"]), "enabled": int(purchase["units"]) > 0, "action": {"action": "community_lever", "do": "buy"}},
		{"text": "Levy %d" % levied, "enabled": levied > 0 and wait == 0, "action": {"action": "community_lever", "do": "levy"}},
	]}
