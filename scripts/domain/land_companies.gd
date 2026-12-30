class_name LandCompanies
extends RefCounted

# Those who live by taking from land that isn't theirs (owner, 2026-12-30; docs/LAND_WAYS.md, LW2). Two kinds:
#
# - One means to last: it pays a little every year, cuts so that the wood grows again, and stays ten years.
# - The other takes and moves on: it pays all at once, strips the place in two years, and leaves the stumps.
#
# They come to the town's gate for its woods or its fish (offer). Turned away, a company goes to a neighbour, and that
# country's land goes instead (elsewhere, FarLand). And the town's own families do it to others: one that means its living to
# last, or one that takes, asks to buy rights abroad (ask). It sends timber or fish home, the town's own woods stand, and
# somewhere else they don't. How the families here feel about either follows from how they see the land (LandWays).
#
# Kept in City.product_lines["land_companies"]: {"quiet" (the day the next may come), "offer" and "here" {"kind", "what", "name", "from", "pay"
# (a year, or all at once), "day", "to" {"id", "name"}, "at", "until", "left" (timber it may still take)}, "scars" [{"at", "kind", "what", "name",
# "since", "until", "stumps" [tile]}], "ask" and "ventures" [{"family", "name", "kind", "what", "id", "town", "day", "until", "sent",
# "over" (why it ended)}], "elsewhere" [{"id", "town", "what", "kind", "name", "until"}], "news" {"day", "lines"}}.

const PART: String = "land_companies"
const LAST: String = LandWays.LAST
const TAKE: String = LandWays.TAKE
const WOODS: String = FarLand.WOODS
const FISH: String = FarLand.FISH
const RIGHTS: Dictionary = {WOODS: "fell in", FISH: "fish"}

static func is_on(city: City) -> bool:
	return WholeWorld.has_part(city, PART) and ProductLines.is_on(city) and not city.local_map.is_empty()

static func get_state(city: City) -> Dictionary:
	return city.product_lines.get(PART, {})

static func name_company(city: City, salt: int) -> String:
	return "the %s Company" % FamilyNames.LINEAGES[posmod(hash([city.founding_seed, salt, "company"]), FamilyNames.LINEAGES.size())]

static func roll(city: City, salt: String) -> int:
	return posmod(hash([city.founding_seed, city.tile, city.construction.day, salt]), 1000)

# --- The month ----------------------------------------------------------------------------------------------------------

static func advance_month(city: City) -> void:
	if not is_on(city):
		return
	var state: Dictionary = ProductLines.get_table(city, PART)
	var today: int = city.construction.day
	if state.is_empty():
		state.merge({"quiet": EconomyBalance.COMPANY_FROM_DAY, "scars": [], "ventures": [], "elsewhere": []})
	if state.has("here"):
		work(city, state)
	for venture: Dictionary in state["ventures"]:
		if not venture.has("over"):
			send_home(city, state, venture)
	if today % Calendar.DAYS_PER_YEAR < Calendar.DAYS_PER_MONTH:
		note_far(city, state)
	for part: String in ["offer", "ask"]:
		if state.has(part) and today - int(state[part]["day"]) >= EconomyBalance.PETITION_EXPIRY_DAYS * 2:
			# No answer is a no: a company doesn't wait, and a family lets it be.
			act(city, {"part": part, "say": "no"})
	if today < int(state["quiet"]) or state.has("offer") or state.has("ask"):
		return
	var asked: Dictionary = find_venture(city, state)
	if not asked.is_empty() and (roll(city, "which") < 500 or state.has("here")):
		state["ask"] = asked
	elif not state.has("here"):
		var offer: Dictionary = make_offer(city, state)
		if offer.is_empty():
			if not asked.is_empty():
				state["ask"] = asked
			return
		state["offer"] = offer

static func rest(city: City, state: Dictionary) -> void:
	state["quiet"] = city.construction.day + EconomyBalance.COMPANY_EVERY_DAYS + roll(city, "rest") * Calendar.DAYS_PER_YEAR / 1000

static func tell(city: City, state: Dictionary, line: String) -> void:
	state["news"] = {"day": city.construction.day, "lines": [line]}

# --- One at the gate ------------------------------------------------------------------------------------------------------

static func make_offer(city: City, state: Dictionary) -> Dictionary:
	var timber: int = count_open_timber(city)
	var can: Array[String] = []
	if timber >= EconomyBalance.COMPANY_LEAST_TIMBER:
		can.append(WOODS)
	if city.land.get_capacity(FISH) > 0.0 and city.land.fish_stock >= 0.6 and find_camp(city, FISH).x >= 0:
		can.append(FISH)
	if can.is_empty():
		return {}
	var what: String = can[roll(city, "what") % can.size()]
	var kind: String = TAKE if roll(city, "kind") < 550 else LAST
	var offer: Dictionary = {"kind": kind, "what": what, "name": name_company(city, city.construction.day), "day": city.construction.day, "to": find_neighbour(city, what, kind), "from": get_reference(city, what, kind)}
	offer["left"] = roundi(float(timber) * (EconomyBalance.COMPANY_TAKES if kind == TAKE else EconomyBalance.COMPANY_CUTS)) if what == WOODS else 0
	offer["pay"] = roundi(maxf(EconomyBalance.COMPANY_PAY_LEAST, float(city.get_total_population())) * float(EconomyBalance.COMPANY_PAYS[kind]))
	return offer

# What it did last, in a town the player's own knows of, whose land is as one of its kind leaves it. "" where there is none.
static func get_reference(city: City, what: String, kind: String) -> String:
	for town: Dictionary in NationTrade.get_towns(city):
		var share: float = float((town.get("far", {}) as Dictionary).get(what, -1.0))
		if share >= 0.0 and (share < 0.55 if kind == TAKE else share > 0.75):
			return "It worked at %s before. %s" % [town["name"], FarLand.describe_left(share, what)]
	return ""

# Where else it could go, the nearest that would let it: those who hold their land holy let no one, and those who keep it none that strips it.
static func find_neighbour(city: City, what: String, kind: String, own: bool = false) -> Dictionary:
	for town: Dictionary in NationTrade.get_towns(city):
		var far: Dictionary = town.get("far", {})
		if float(far.get(what, -1.0)) < 0.4 or bool(far["city"]) or far["sees"] == LandWays.HOLY or far["sees"] == LandWays.KEEP and kind == TAKE:
			continue
		if own and get_ventures(city).any(func(venture: Dictionary) -> bool: return not venture.has("over") and int(venture["id"]) == int(town["id"])):
			continue
		return {"id": int(town["id"]), "name": town["name"]}
	return {}

static func count_open_timber(city: City) -> int:
	var sum: int = 0
	for y: int in city.local_map.size():
		for x: int in (city.local_map[y] as Array).size():
			if city.woodland.is_fellable(Vector2i(x, y)):
				sum += TownWoodland.get_timber(city.local_map[y][x])
	return sum

# Where it sets up: the thickest stand clear of the town's heart, or the shore with most water by it.
static func find_camp(city: City, what: String) -> Vector2i:
	var middle: Vector2i = city.logistics.map_size() / 2
	var best: Vector2i = Vector2i(-1, -1)
	var most: int = 5
	for y: int in range(3, city.local_map.size() - 3, 2):
		for x: int in range(3, (city.local_map[y] as Array).size() - 3, 2):
			var at: Vector2i = Vector2i(x, y)
			if (at - middle).length_squared() < EconomyBalance.COMPANY_CLEAR_OF_HEART * EconomyBalance.COMPANY_CLEAR_OF_HEART or city.local_map[y][x].get("occupied", false) == true or city.local_map[y][x]["type"] != "ground":
				continue
			var count: int = 0
			for dy: int in range(-3, 4):
				for dx: int in range(-3, 4):
					var tile: Vector2i = at + Vector2i(dx, dy)
					count += 1 if (city.woodland.is_fellable(tile) if what == WOODS else city.local_map[tile.y][tile.x]["type"] == "water") else 0
			if count > most:
				most = count
				best = at
	return best

static func begin_work(city: City, state: Dictionary, offer: Dictionary) -> void:
	var here: Dictionary = offer.duplicate(true)
	here["at"] = find_camp(city, offer["what"])
	here["day"] = city.construction.day
	here["until"] = city.construction.day + Calendar.DAYS_PER_YEAR * int(EconomyBalance.COMPANY_YEARS[offer["kind"]])
	state["here"] = here
	(state["scars"] as Array).append({"at": here["at"], "kind": here["kind"], "what": here["what"], "name": here["name"], "since": city.construction.day, "until": -1, "stumps": []})
	city.settlement.record("company_%d" % city.construction.day, "The town let %s %s its %s" % [here["name"], RIGHTS[here["what"]], "woods" if here["what"] == WOODS else "water"])
	pay(city, state)
	city.logistics.mark_layout_changed()

# Into the community's own stores: coin where the town uses it, food where it doesn't.
static func pay(city: City, state: Dictionary) -> void:
	var worth: float = float(state["here"]["pay"])
	if uses_coin(city):
		city.add_resource(NationCoin.COIN, NationCoin.to_coins(city, worth), "company")
	else:
		city.add_resource("food", roundi(worth), "company")

static func uses_coin(city: City) -> bool:
	return NationCoin.is_on(city) and city.nation.has("metal") and city.nation.has("many")

static func name_pay(city: City, worth: int) -> String:
	return NationCoin.name_amount(city, NationCoin.to_coins(city, float(worth))) if uses_coin(city) else "%s food" % TownLenses.thousands(worth)

static func work(city: City, state: Dictionary) -> void:
	var here: Dictionary = state["here"]
	var scar: Dictionary = (state["scars"] as Array).back()
	var months: int = int(EconomyBalance.COMPANY_YEARS[here["kind"]]) * 12
	if here["what"] == FISH:
		city.land.fish_stock = maxf(0.02, city.land.fish_stock - float(EconomyBalance.COMPANY_FISHES[here["kind"]]))
	else:
		var due: int = int(here["left"]) / maxi(1, (int(here["until"]) - city.construction.day) / Calendar.DAYS_PER_MONTH + 1) if here["kind"] == TAKE else int(here["left"]) / 12
		var cut: int = fell_round(city, here["at"], due, here["kind"] == LAST, scar["stumps"])
		if here["kind"] == TAKE:
			here["left"] = maxi(0, int(here["left"]) - cut)
	if here["kind"] == LAST and (city.construction.day - int(here["day"])) % Calendar.DAYS_PER_YEAR < Calendar.DAYS_PER_MONTH and city.construction.day - int(here["day"]) >= Calendar.DAYS_PER_YEAR and city.construction.day < int(here["until"]):
		pay(city, state)
	if city.construction.day >= int(here["until"]) or months <= 0:
		leave(city, state, "%s has had its %d years, and is gone. %s" % [cap(here["name"]), int(EconomyBalance.COMPANY_YEARS[here["kind"]]), describe_after(here)])

static func describe_after(here: Dictionary) -> String:
	if here["what"] == WOODS:
		return "Its stumps are the town's now." if here["kind"] == TAKE else "Where it cut first, the wood is ready to cut again."
	return "The nets come up nearly empty." if here["kind"] == TAKE else "There are fish yet."

# Round its camp, nearest first, so the clearing spreads from there. Returns the timber cut.
static func fell_round(city: City, camp: Vector2i, amount: int, spares: bool, stumps: Array) -> int:
	var trees: Array[Vector2i] = []
	for y: int in city.local_map.size():
		for x: int in (city.local_map[y] as Array).size():
			if city.woodland.is_fellable(Vector2i(x, y)):
				trees.append(Vector2i(x, y))
	trees.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = (a - camp).length_squared()
		var db: int = (b - camp).length_squared()
		return da < db or da == db and TownWoodland.is_before(a, b))
	var cut: int = 0
	for tile: Vector2i in trees:
		if cut >= amount:
			break
		cut += city.woodland.cut_from(tile, amount - cut, spares)
		if not city.woodland.is_wooded(tile) and stumps.size() < EconomyBalance.COMPANY_STUMPS_KEPT:
			stumps.append(tile)
	return cut

static func leave(city: City, state: Dictionary, line: String) -> void:
	(state["scars"] as Array).back()["until"] = city.construction.day
	city.settlement.record("company_gone_%d" % city.construction.day, line.trim_suffix("."))
	tell(city, state, line)
	state.erase("here")
	rest(city, state)

# --- Turned away, and abroad ------------------------------------------------------------------------------------------------

# As each year opens: what is taken this year from land the player's town sent someone to, by a word or by a no.
static func note_far(city: City, state: Dictionary) -> void:
	state["elsewhere"] = (state["elsewhere"] as Array).filter(func(gone: Dictionary) -> bool: return int(gone["until"]) > city.construction.day)
	for gone: Dictionary in state["elsewhere"]:
		FarLand.note(city, int(gone["id"]), gone["what"], int(EconomyBalance.FAR_TAKES[gone["kind"]]), gone["name"], false)
	for venture: Dictionary in state["ventures"]:
		if not venture.has("over"):
			FarLand.note(city, int(venture["id"]), venture["what"], int(EconomyBalance.FAR_TAKES[venture["kind"]]), "%s of %s" % [venture["name"], city.name], true)

static func go_elsewhere(city: City, state: Dictionary, offer: Dictionary) -> void:
	var to: Dictionary = offer.get("to", {})
	if to.is_empty():
		return
	(state["elsewhere"] as Array).append({"id": to["id"], "town": to["name"], "what": offer["what"], "kind": offer["kind"], "name": offer["name"], "until": city.construction.day + Calendar.DAYS_PER_YEAR * int(EconomyBalance.COMPANY_YEARS[offer["kind"]])})
	FarLand.note(city, int(to["id"]), offer["what"], int(EconomyBalance.FAR_TAKES[offer["kind"]]), offer["name"], false)

static func get_ventures(city: City) -> Array:
	return get_state(city).get("ventures", [])

# The family with most of its own, of those whose way it is, that has none abroad already.
static func find_venture(city: City, state: Dictionary) -> Dictionary:
	if city.households.size() < EconomyBalance.VENTURE_FROM_FAMILIES or (state["ventures"] as Array).filter(func(venture: Dictionary) -> bool: return not venture.has("over")).size() >= EconomyBalance.VENTURES_AT_ONCE:
		return {}
	var best: Household = null
	var most: float = EconomyBalance.VENTURE_LEAST_WORTH
	for household: Household in LandWays.get_holders(city, [LAST, TAKE]):
		var worth: float = HouseInfluence.get_worth(household)
		if worth > most and household.get_fit_adults() > 0 and not (state["ventures"] as Array).any(func(venture: Dictionary) -> bool: return int(venture["family"]) == household.id):
			most = worth
			best = household
	if best == null:
		return {}
	var kind: String = LandWays.get_way(city, best)
	for what: String in ([WOODS, FISH] if roll(city, "venture") < 700 else [FISH, WOODS]):
		var to: Dictionary = find_neighbour(city, what, kind, true)
		if not to.is_empty():
			return {"family": best.id, "name": FamilyNames.get_full(city, best), "kind": kind, "what": what, "id": to["id"], "town": to["name"], "day": city.construction.day}
	return {}

static func send_home(city: City, state: Dictionary, venture: Dictionary) -> void:
	var household: Household = city.get_household_by_id(int(venture["family"]))
	if household == null:
		end_venture(city, state, venture, "%s's family is no longer here, and its men at %s went their own ways." % [venture["name"], venture["town"]])
		return
	if city.construction.day >= int(venture["until"]):
		end_venture(city, state, venture, "%s's years at %s are over. %d %s came home from there." % [venture["name"], venture["town"], int(venture["sent"]), "wood" if venture["what"] == WOODS else "food"])
		return
	var good: String = "wood" if venture["what"] == WOODS else "food"
	var amount: int = int(EconomyBalance.VENTURE_SENDS[venture["kind"]])
	# The town lets it use its name and its road, and has a part of every load for it.
	var part: int = roundi(float(amount) * EconomyBalance.VENTURE_TOWN_PART)
	TownLedger.credit(city, household, good, amount - part, "from abroad")
	city.add_resource(good, part, "from abroad")
	venture["sent"] = int(venture["sent"]) + amount

static func end_venture(city: City, state: Dictionary, venture: Dictionary, line: String) -> void:
	venture["over"] = city.construction.day
	city.settlement.record("venture_over_%d_%d" % [city.construction.day, int(venture["id"])], line.trim_suffix("."))
	tell(city, state, line)

# Nothing is left there (FarLand.hear): those who took it come home.
static func on_stripped(city: City, id: int, what: String, place: String) -> void:
	var state: Dictionary = get_state(city)
	for venture: Dictionary in get_ventures(city):
		if not venture.has("over") and int(venture["id"]) == id and venture["what"] == what:
			end_venture(city, state, venture, "There is nothing left to take at %s, and %s's men came home. %d %s came from there in all. Families from there are on the road." % [place, venture["name"], int(venture["sent"]), "wood" if what == WOODS else "food"])
	for gone: Dictionary in state.get("elsewhere", []):
		if int(gone["id"]) == id and gone["what"] == what:
			gone["until"] = city.construction.day
			tell(city, state, "%s, which this town turned away, has taken all there was at %s. Families from there are on the road." % [cap(gone["name"]), place])

# --- What is answered ---------------------------------------------------------------------------------------------------------

# {"action": "land_companies", "part": "offer", "ask" or "here", "say"} (main).
static func act(city: City, option: Dictionary) -> void:
	var state: Dictionary = get_state(city)
	var part: String = str(option["part"])
	if not state.has(part):
		return
	var asked: Dictionary = state[part]
	var yes: bool = str(option["say"]) != "no"
	match part:
		"offer":
			state.erase("offer")
			feel(city, 1.0 if asked["kind"] == TAKE else 0.4, yes)
			if yes:
				begin_work(city, state, asked)
				tell(city, state, "%s paid %s and sent its people out to the %s." % [cap(asked["name"]), name_pay(city, int(asked["pay"])), "woods" if asked["what"] == WOODS else "shore"])
			else:
				go_elsewhere(city, state, asked)
				rest(city, state)
				tell(city, state, "%s went on to %s, and bought there what it could not buy here." % [cap(asked["name"]), asked["to"]["name"]] if not (asked["to"] as Dictionary).is_empty() else "%s went away. No place near would have it." % cap(asked["name"]))
		"here":
			feel(city, 0.5, false)
			var here: Dictionary = asked.duplicate()
			leave(city, state, "The town sent %s off before its time." % asked["name"])
			go_elsewhere(city, state, here)
		"ask":
			state.erase("ask")
			rest(city, state)
			var household: Household = city.get_household_by_id(int(asked["family"]))
			if household == null:
				return
			if not yes:
				city.social.adjust_trust(household, -EconomyBalance.VENTURE_TRUST, "what it may do abroad")
				tell(city, state, "%s stays home. The land at %s is no worse for this town." % [asked["name"], asked["town"]])
				return
			if str(option["say"]) == "last" and asked["kind"] == TAKE:
				asked["kind"] = LAST
				city.social.adjust_trust(household, -EconomyBalance.VENTURE_TRUST * 0.5, "what it may do abroad")
			else:
				city.social.adjust_trust(household, EconomyBalance.VENTURE_TRUST, "what it may do abroad")
			feel(city, 0.3 if asked["kind"] == TAKE else 0.1, true)
			asked.merge({"until": city.construction.day + Calendar.DAYS_PER_YEAR * int(EconomyBalance.COMPANY_YEARS[asked["kind"]]), "sent": 0})
			(state["ventures"] as Array).append(asked)
			FarLand.note(city, int(asked["id"]), asked["what"], int(EconomyBalance.FAR_TAKES[asked["kind"]]), "%s of %s" % [asked["name"], city.name], true)
			city.settlement.record("venture_%d" % city.construction.day, "%s bought the right to %s the %s at %s" % [asked["name"], RIGHTS[asked["what"]], "woods" if asked["what"] == WOODS else "water", asked["town"]])
			tell(city, state, "%s set out for %s with carts and %s." % [asked["name"], asked["town"], "axes" if asked["what"] == WOODS else "nets"])

# How families take it that land was sold to be used up, or was not: by how each sees the land.
static func feel(city: City, weight: float, sold: bool) -> void:
	for household: Household in city.households:
		var felt: float = float(EconomyBalance.COMPANY_FELT.get(LandWays.get_way(city, household), 0.0)) * weight
		if felt != 0.0:
			city.social.adjust_trust(household, felt if sold else -felt, "land sold to be used" if sold else "land not sold")

# For keepers and scripted players: what the more families would have.
static func choose(city: City) -> Dictionary:
	var state: Dictionary = get_state(city)
	var keep: int = LandWays.get_holders(city, [LandWays.HOLY, LandWays.KEEP]).size()
	var use: int = LandWays.get_holders(city, [LAST, TAKE]).size()
	if state.has("offer"):
		return {"part": "offer", "say": "yes" if (use > keep if state["offer"]["kind"] == TAKE else use * 3 >= keep) else "no"}
	if state.has("ask"):
		return {"part": "ask", "say": "yes" if state["ask"]["kind"] == LAST or use >= keep else "last"}
	return {}

# --- For the player -------------------------------------------------------------------------------------------------------------

static func cap(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

static func name_some(city: City, ways: Array) -> String:
	var some: Array[Household] = LandWays.get_holders(city, ways)
	return "none" if some.is_empty() else ", ".join(some.slice(0, 3).map(func(household: Household) -> String: return city.get_household_label(household.id))) + (" and %d more" % (some.size() - 3) if some.size() > 3 else "")

static func get_cards(city: City) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	var state: Dictionary = get_state(city)
	if state.is_empty() or not is_on(city):
		return cards
	var news: Dictionary = state.get("news", {})
	if not news.is_empty() and city.construction.day - int(news["day"]) < EconomyBalance.CALL_NEWS_DAYS:
		cards.append({"title": "Land bought and sold", "lines": (news["lines"] as Array).duplicate(), "buttons": [], "alert": false})
	var say: Callable = func(text: String, part: String, answer: String) -> Dictionary: return {"text": text, "action": {"action": PART, "part": part, "say": answer}}
	if state.has("offer"):
		var offer: Dictionary = state["offer"]
		var is_woods: bool = offer["what"] == WOODS
		var years: int = int(EconomyBalance.COMPANY_YEARS[offer["kind"]])
		var lines: Array = []
		if offer["kind"] == TAKE:
			lines.append("It pays %s today, once. In %d years it takes %s, and goes." % [name_pay(city, int(offer["pay"])), years, "%s wood, about half of all that may be felled here" % TownLenses.thousands(int(offer["left"])) if is_woods else "nearly all the fish there are"])
		else:
			lines.append("It pays %s now and each year for %d years. %s" % [name_pay(city, int(offer["pay"])), years, "It cuts about %d wood a year, above the root, so that it grows again." % int(offer["left"]) if is_woods else "It lets the young fish go, and leaves more than half."])
		if str(offer["from"]) != "":
			lines.append(offer["from"])
		lines.append("Woods the town keeps are not for sale. The rest, its own cutters lose." if is_woods else "The town's own fishers fish the same water.")
		lines.append("If you refuse, it goes to %s." % offer["to"]["name"] if not (offer["to"] as Dictionary).is_empty() else "If you refuse, no place near would have it.")
		lines.append("Glad to sell: %s. Against: %s." % [name_some(city, [LAST, TAKE]), name_some(city, [LandWays.HOLY, LandWays.KEEP])])
		cards.append({"title": "%s wants to buy the right to %s your %s" % [cap(offer["name"]), RIGHTS[offer["what"]], "woods" if is_woods else "water"], "lines": lines, "buttons": [say.call("Sell the right", "offer", "yes"), say.call("Turn it away", "offer", "no")], "alert": true})
	if state.has("ask"):
		var asked: Dictionary = state["ask"]
		var good: String = "wood" if asked["what"] == WOODS else "food"
		var far: Dictionary = {}
		for town: Dictionary in NationTrade.get_towns(city):
			if int(town["id"]) == int(asked["id"]):
				far = town.get("far", {})
		var sends: Callable = func(kind: String) -> String: return "%d %s a month for %d years, a third of it to the town" % [int(EconomyBalance.VENTURE_SENDS[kind]), good, int(EconomyBalance.COMPANY_YEARS[kind])]
		var lines: Array = ["\"Why cut our own, when they will sell theirs?\" It would send home %s." % sends.call(asked["kind"])]
		if not far.is_empty():
			lines.append("At %s: %s" % [asked["town"], " ".join(FarLand.get_lines(far))])
		if asked["kind"] == TAKE:
			lines.append("It means to take all it can and come home. Families there who live by it would have to leave.")
			lines.append("Made to leave enough to grow again, it would send %s." % sends.call(LAST))
		var buttons: Array = [say.call("Give it leave", "ask", "yes")]
		if asked["kind"] == TAKE:
			buttons.append(say.call("Only if it leaves enough to grow", "ask", "last"))
		buttons.append(say.call("Not in this town's name", "ask", "no"))
		cards.append({"title": "%s wants to %s the %s at %s" % [asked["name"], RIGHTS[asked["what"]], "woods" if asked["what"] == WOODS else "water", asked["town"]], "lines": lines, "buttons": buttons, "alert": true})
	return cards

# On the Community page, under how families see the land: who works whose.
static func get_blocks(city: City) -> Array:
	var state: Dictionary = get_state(city)
	if state.is_empty() or not is_on(city):
		return []
	var lines: Array = []
	var buttons: Array = []
	if state.has("here"):
		var here: Dictionary = state["here"]
		lines.append("%s %s here until year %d." % [cap(here["name"]), "fells" if here["what"] == WOODS else "fishes", int(here["until"]) / Calendar.DAYS_PER_YEAR + 1])
		buttons.append({"text": "Send it off before its time", "action": {"action": PART, "part": "here", "say": "no"}})
	for scar: Dictionary in state["scars"]:
		if int(scar["until"]) >= 0:
			lines.append("%s %s here, year %d to year %d." % [cap(scar["name"]), "felled" if scar["what"] == WOODS else "fished", int(scar["since"]) / Calendar.DAYS_PER_YEAR + 1, int(scar["until"]) / Calendar.DAYS_PER_YEAR + 1])
	for venture: Dictionary in state["ventures"]:
		var good: String = "wood" if venture["what"] == WOODS else "food"
		lines.append("%s %s at %s: %d %s sent home%s." % [venture["name"], "works" if not venture.has("over") else "worked", venture["town"], int(venture["sent"]), good, " so far" if not venture.has("over") else ""])
	for gone: Dictionary in state["elsewhere"]:
		lines.append("%s, turned away here, is at %s." % [cap(gone["name"]), gone["town"]])
	return [] if lines.is_empty() else [{"kind": "card", "title": "Land bought and sold", "lines": lines, "buttons": buttons, "columns": 1}]

static func get_scars(city: City) -> Array:
	return get_state(city).get("scars", [])

# One of those whose land was taken bare (TradeWake.settle_in): it knows who came with the axes, or who sent them on.
static func settle_in(city: City, household: Household, comer: Dictionary) -> void:
	var line: String = "whose %s went to %s" % [comer["land"], comer["by"]]
	for venture: Dictionary in get_ventures(city):
		var there: Household = city.get_household_by_id(int(venture["family"]))
		if int(venture["id"]) == int(comer["town"]) and there != null and there != household:
			HouseholdMemory.touch_tie(city, household, there, -1, "They took the last of our %s at %s" % [comer["land"], comer["name"]])
	city.settlement.record("stripped_came_%d" % household.id, "A family from %s came to the gate, %s" % [comer["name"], line])
