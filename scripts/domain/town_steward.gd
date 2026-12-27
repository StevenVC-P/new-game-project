class_name TownSteward
extends RefCounted

# A family that keeps a town for the player (docs/REALM.md, R1). The player says who, and one thing they ask of it (the
# charge). From then on it decides what the player would: petitions, the council, orders, works, trade, the militia.
#
# - It rules by its own view of how people should live: what it holds to answers the five questions a player's world
#   view does (TownRule.QUESTIONS), and it uses the player's controls and no others.
# - The charge is asked, not obeyed. Where it goes against the family's own view, the family follows it if it is loyal
#   enough, and otherwise does as it thinks right. The letters say which.
# - It changes who owns what's made a step at a time, at councils, as its people see it do.
# - Families judge who is set over them (TownRegard.judge_appointment), and judge a loved one's removal.
# - Each council it writes: what was decided, what the town lacks, how its people take to it.
# - It is a family like any other. When it is gone a child of its house may take the post up; else the town comes back
#   to the player.
#
# Kept in City.steward, empty until the player chooses: "id", "since", "charge", "tally" ({act: count} since the last
# letter), "letters" ([{"day", "lines"}], the latest last), "news", and what KeeperClaims keeps. A town no one was ever sent to keeps nothing.

const META: String = "stewards"
const FREE: String = "free"
const FED: String = "fed"
const GROW: String = "grow"
const HOLD: String = "hold"
# Asked only where the player has another town (get_charges).
const SEND: String = "send"
const CHARGES: Array[String] = [FREE, FED, GROW, HOLD, SEND]
const CHARGE_NAMES: Dictionary = {FREE: "Do as you see fit", FED: "Keep them fed", GROW: "Make it grow", HOLD: "Hold it against all comers", SEND: "Send home what you can"}
# What each asks of the five questions.
const CHARGE_ASKS: Dictionary = {FREE: {}, FED: {"good": "security"}, GROW: {"good": "growth", "belong": "anyone"}, HOLD: {"outsiders": "arm"}, SEND: {"outsiders": "trade"}}
# What a family holds to, and which way it leans on each question.
const LEANS: Dictionary = {
	"own": {"common": ["sharing", "common_stores", "communal_labor", "charitable"], "family": ["private_holdings", "acquisitive", "landholding", "solitary", "each_to_their_own"]},
	"decide": {"families": ["self_governing", "free_spirited", "egalitarian"], "office": ["hierarchical", "lawful", "deferential", "traditionalist"]},
	"belong": {"anyone": ["welcoming", "cosmopolitan", "charitable", "adaptable"], "ours": ["clannish", "insular", "rooted", "proud", "close_knit"]},
	"good": {"growth": ["acquisitive", "daring", "hopeful", "reformist", "many_children", "monument_makers"], "security": ["thrifty", "steady", "fatalistic", "cautious", "austere", "simple_living"]},
	"outsiders": {"trade": ["coin_minded", "cosmopolitan", "fair_dealers", "hagglers", "road", "peaceable"], "apart": ["insular", "old_ways", "self_reliant"], "arm": ["martial", "defenders", "conquerors", "shield"]},
}
const AXIS_LEANS: Dictionary = {"decide": [HouseholdCharacter.ASSERTIVENESS, "office", "families"], "good": [HouseholdCharacter.RISK, "growth", "security"]}
const WOULD: Dictionary = {
	"own": {"common": "hold what's made in common", "family": "leave each family what it makes"},
	"decide": {"families": "let families decide for themselves", "office": "decide for them"},
	"belong": {"anyone": "take in anyone who asks", "ours": "take in only those who share the town's ways"},
	"good": {"growth": "build and grow", "security": "fill the stores first"},
	"outsiders": {"trade": "send its goods abroad", "apart": "keep to itself", "arm": "drill the militia and build watch posts"},
}
const PRESETS: Dictionary = {"common": "communal", "family": "private"}

static func is_on(city: City) -> bool:
	return TownPetitions.is_on(city) and TownCompact.is_set(city) and (bool(city.steward.get("on", false)) or city.has_meta(META))

static func turn_on(city: City) -> void:
	city.steward["on"] = true

static func is_kept(city: City) -> bool:
	return int(city.steward.get("id", -1)) >= 0

static func get_keeper(city: City) -> Household:
	return city.get_household_by_id(int(city.steward["id"])) if is_kept(city) else null

# --- What a family would do ----------------------------------------------------------------------------------------------

# Its answers to the questions it has a view on: {question: answer}.
static func get_view(household: Household) -> Dictionary:
	var view: Dictionary = {}
	for question: String in LEANS:
		var best: String = ""
		var most: int = 0
		var tied: bool = false
		for answer: String in LEANS[question]:
			var pull: int = 0
			for value: String in LEANS[question][answer]:
				pull += HouseholdCharacter.get_strength(household, value)
			if AXIS_LEANS.has(question):
				var lean: int = HouseholdCharacter.get_axis(household, AXIS_LEANS[question][0])
				if (lean > 0 and answer == AXIS_LEANS[question][1]) or (lean < 0 and answer == AXIS_LEANS[question][2]):
					pull += absi(lean)
			if pull > most:
				best = answer
				most = pull
				tied = false
			elif pull == most:
				tied = true
		if most > 0 and not tied:
			view[question] = best
	return view

# How far it would go against its own view because the player asks: {"score" (0 or more follows), "terms"}.
static func get_loyalty(city: City, household: Household) -> Dictionary:
	var terms: Array = []
	if household.trust != 0:
		FamilyInitiative.add(terms, 0.5 * household.trust, "it trusts you" if household.trust > 0 else "it doesn't trust you")
	for value: String in ["deferential", "lawful", "honor_bound"]:
		if HouseholdCharacter.get_strength(household, value) > 0:
			FamilyInitiative.add(terms, 0.5 * HouseholdCharacter.get_strength(household, value), "it keeps its word to those above it")
	for value: String in ["self_governing", "free_spirited", "proud"]:
		if HouseholdCharacter.get_strength(household, value) > 0:
			FamilyInitiative.add(terms, -0.5 * HouseholdCharacter.get_strength(household, value), "it takes orders from no one")
	if household.hardship_points > 0:
		FamilyInitiative.add(terms, -0.5 * household.hardship_points, "life has been hard under you")
	KeeperClaims.add_loyalty(city, household, terms)
	return {"score": FamilyInitiative.sum(terms), "terms": terms}

# Where the charge goes against its view: [question].
static func get_quarrel(household: Household, charge: String) -> Array[String]:
	var view: Dictionary = get_view(household)
	var quarrel: Array[String] = []
	for question: String in CHARGE_ASKS[charge]:
		if view.has(question) and view[question] != CHARGE_ASKS[charge][question]:
			quarrel.append(question)
	return quarrel

# The answers it rules by: its own, and the charge's where it has none or is loyal enough to yield.
static func get_answers(city: City, household: Household, charge: String) -> Dictionary:
	var answers: Dictionary = get_view(household)
	var yields: bool = float(get_loyalty(city, household)["score"]) >= 0.0
	for question: String in CHARGE_ASKS[charge]:
		if yields or not answers.has(question):
			answers[question] = CHARGE_ASKS[charge][question]
	return answers

static func get_charges(city: City) -> Array:
	return CHARGES.filter(func(charge: String) -> bool: return charge != SEND or not SisterTowns.get_towns(city).is_empty())

# --- Sending one ----------------------------------------------------------------------------------------------------

static func get_candidates(city: City) -> Array[Household]:
	var found: Array[Household] = []
	for entry: Dictionary in TownRegard.get_ranked(city, EconomyBalance.STEWARD_CANDIDATES + 1):
		var household: Household = entry["household"]
		if household.id != int(city.steward.get("id", -1)) and household.working_adults > 0 and found.size() < EconomyBalance.STEWARD_CANDIDATES:
			found.append(household)
	return found

# The families for and against it, as they would take the news.
static func count_opinion(city: City, chosen: Household) -> Dictionary:
	var opinion: Dictionary = {"for": 0, "against": 0}
	for observer: Household in city.households:
		if observer != chosen:
			var score: float = float(TownRegard.judge_appointment(city, observer, chosen, false)["score"])
			if score >= TownRegard.SUPPORT_AT:
				opinion["for"] += 1
			elif score <= TownRegard.DOUBT_AT:
				opinion["against"] += 1
	return opinion

static func appoint(city: City, chosen: Household, charge: String = FREE) -> bool:
	if not is_on(city) or chosen == null or not city.households.has(chosen) or int(city.steward.get("id", -1)) == chosen.id or not CHARGES.has(charge):
		return false
	if get_keeper(city) != null:
		dismiss(city)
	take_post(city, chosen, charge)
	HouseholdMemory.experience(city, chosen, "honoured", "The town was given into its keeping", null, {"benefit": 1, "category": TownSocial.RECOGNITION_CIVIC})
	for observer: Household in city.households:
		if observer == chosen:
			continue
		var score: float = float(TownRegard.judge_appointment(city, observer, chosen, false)["score"])
		if score >= TownRegard.SUPPORT_AT:
			city.social.adjust_trust(observer, EconomyBalance.STEWARD_WELCOME, "a keeper it backs")
		elif score <= TownRegard.DOUBT_AT:
			city.social.adjust_trust(observer, -EconomyBalance.STEWARD_WELCOME, "a keeper it doubts")
	return true

static func take_post(city: City, chosen: Household, charge: String, line: String = "%s was given the keeping of the town") -> void:
	city.steward.erase("claim")
	city.steward["id"] = chosen.id
	city.steward["since"] = city.construction.day
	city.steward["charge"] = charge
	city.steward["tally"] = {}
	city.steward["news"] = ""
	if not city.steward.has("letters"):
		city.steward["letters"] = []
	city.settlement.record("steward_%d" % chosen.id, line % FamilyNames.get_full(city, chosen))

# The player keeps the town again. Those who were fond of the keeper take it badly, and so does the keeper.
static func dismiss(city: City) -> bool:
	var keeper: Household = get_keeper(city)
	KeeperClaims.take_back(city)
	vacate(city, "")
	if keeper == null:
		return false
	city.social.adjust_trust(keeper, -EconomyBalance.STEWARD_DISMISSED, "the town was taken out of its keeping")
	for observer: Household in city.households:
		if observer != keeper and HouseholdMemory.get_disposition(observer, keeper.id) > 0:
			city.social.adjust_trust(observer, -EconomyBalance.STEWARD_WELCOME, "a keeper it was fond of, dismissed")
	return true

static func vacate(city: City, news: String) -> void:
	for part: String in ["id", "since", "charge", "tally", "claim"]:
		city.steward.erase(part)
	city.steward["news"] = news

static func set_charge(city: City, charge: String) -> bool:
	if not is_kept(city) or not CHARGES.has(charge) or city.steward["charge"] == charge:
		return false
	city.steward["charge"] = charge
	return true

# --- Its days -----------------------------------------------------------------------------------------------------------

# At the end of the day, after the day's petitions (City.tick): so nothing brought to a kept town waits for the player.
static func advance_day(city: City) -> void:
	DayRunner.run_all(get_day_parts(city))

static func get_day_parts(city: City) -> Array:
	if not is_kept(city):
		return []
	var keeper: Household = get_keeper(city)
	if keeper == null or keeper.working_adults <= 0:
		# Where the town names its keeper, no one inherits it.
		keeper = KeeperClaims.find_choice(city) if KeeperClaims.get_grant(city) == KeeperClaims.TOWN else find_heir(city, int(city.steward["id"]))
		if keeper == null:
			KeeperClaims.lapse(city)
			vacate(city, "No one is left to keep the town, and it looks to you again.")
			# A governor names the next (Governors.name_keeper).
			if Governors.is_under(city):
				return []
			# The player hears at once: this stops the clock as a petition does (main.pause_for_new_decision).
			city.decisions_opened += 1
			return []
		var charge: String = str(city.steward["charge"])
		take_post(city, keeper, charge)
		city.steward["news"] = ("The town chose %s to keep it." if KeeperClaims.get_grant(city) == KeeperClaims.TOWN else "%s has taken up its family's post.") % FamilyNames.get_full(city, keeper)
	var today: int = city.construction.day
	var council: bool = TownPetitions.is_council_open(city)
	KeeperClaims.advance_day(city, council)
	keeper = get_keeper(city)
	if city.petitions.is_empty() and not council and today % 7 != 0:
		return []
	var answers: Dictionary = get_answers(city, keeper, str(city.steward["charge"]))
	var style: Dictionary = TownRule.build_style(answers, get_living(city))
	style["beliefs"] = {}
	for value: String in HouseholdCharacter.get_held_values(keeper):
		style["beliefs"][value] = HouseholdCharacter.get_strength(keeper, value)
	var note: Callable = func(kind: String) -> void: count(city, kind)
	var parts: Array = []
	if council:
		parts.append(move_compact.bind(city, answers))
		parts.append(deal_with_sisters.bind(city, answers))
	if today % 7 == 0:
		# Asked for only when its turn comes, as the leader keeps the charter by the town as it stands then.
		parts.append(TownRule.get_act_parts.bind(city, today, style, note))
	else:
		parts.append(TownRule.answer_petitions.bind(city, style, note))
		if council:
			parts.append(TownRule.sit_in_council.bind(city, style, note))
	if council:
		parts.append(write_letter.bind(city, keeper, answers))
	return parts

static func count(city: City, kind: String) -> void:
	city.steward["tally"][kind] = int(city.steward["tally"].get(kind, 0)) + 1

# A child of its house, the best regarded first.
static func find_heir(city: City, id: int) -> Household:
	var best: Household = null
	for household: Household in city.households:
		if household.parent_household_id == id and household.working_adults > 0 and (best == null or household.standing > best.standing or (household.standing == best.standing and household.id < best.id)):
			best = household
	return best

# The trade most of the town's families outside the fields already live by, where the player could build on it.
static func get_living(city: City) -> String:
	var hands: Dictionary = {}
	for household: Household in city.households:
		var holding: Building = FamilyInitiative.get_holding(city, household)
		if holding != null:
			var trade: String = BuildingTiers.get_base_type(holding.type)
			hands[trade] = int(hands.get(trade, 0)) + 1
	var best: String = ""
	var most: int = EconomyBalance.STEWARD_LIVING_FROM - 1
	for living: String in TownRule.LIVING:
		var trade: String = str(TownRule.LIVING[living]["trade"])
		if living != "grain" and int(hands.get(trade, 0)) > most:
			best = living
			most = int(hands[trade])
	return best

# One step a council toward what it thinks is right, so a town isn't turned over in a night.
static func move_compact(city: City, answers: Dictionary) -> void:
	# A town that swore to a light hand holds its keeper to it (TownRule.keep_word).
	if not TownCharter.get_aim(city, "light_hand").is_empty():
		return
	if not answers.has("own"):
		return
	var wanted: float = float(EconomyBalance.COMPACT_PRESETS[PRESETS[answers["own"]]])
	for category: String in TownCompact.CATEGORIES:
		var gap: float = wanted - float(city.compact[category])
		if absf(gap) >= EconomyBalance.COMPACT_RATE_STEP - 0.001:
			TownCompact.change_rate(city, category, int(signf(gap)))
			count(city, "compact_up" if gap > 0.0 else "compact_down")

# How it deals with the player's other towns: asked to send home what it can, and willing, it shares everything it can
# spare. Left to itself, one that holds with trade sells, one that holds with sharing or taking people in shares food,
# wood and tools, and the rest send nothing.
static func get_sister_deal(city: City, town: Dictionary, answers: Dictionary) -> Dictionary:
	var outsiders: String = str(answers.get("outsiders", ""))
	if city.steward["charge"] == SEND and outsiders == "trade":
		return {"how": SisterTowns.SHARE, "what": SisterTowns.EVERYTHING}
	if outsiders == "trade" and bool(town["buys"]):
		return {"how": SisterTowns.SELL, "what": SisterTowns.EVERYTHING}
	if outsiders != "apart" and (answers.get("own", "") == "common" or answers.get("belong", "") == "anyone"):
		return {"how": SisterTowns.SHARE, "what": SisterTowns.NEEDS}
	return {"how": SisterTowns.NONE}

static func deal_with_sisters(city: City, answers: Dictionary) -> void:
	for town: Dictionary in SisterTowns.get_towns(city):
		var now: Dictionary = SisterTowns.get_deal(city, town["key"])
		var wanted: Dictionary = get_sister_deal(city, town, answers)
		if now["how"] != wanted["how"]:
			count(city, "sister_" + str(wanted["how"]))
		if now["how"] != wanted["how"] or now["what"] != wanted.get("what", now["what"]):
			SisterTowns.change_deal(city, town["key"], wanted)

# --- Its letters -----------------------------------------------------------------------------------------------------

# What each act was, for the letter: [singular, plural].
const ACTS: Dictionary = {
	"petition_relief_give": ["fed a family that asked", "fed families that asked, %d times"],
	"petition_relief_refuse": ["turned a hungry family away", "turned hungry families away, %d times"],
	"petition_newcomer_welcome": ["took in a family", "took in %d families"],
	"petition_newcomer_turn_away": ["turned a newcomer away", "turned %d newcomers away"],
	"compact_up": ["had families give more of what they make", "had families give more of what they make"],
	"compact_down": ["left families more of what they make", "left families more of what they make"],
	"militia": ["called out the militia", "called out the militia %d times"],
	"master_sent_for": ["sent for a master", "sent for %d masters"],
	"sister_share": ["began sharing with your other towns", "began sharing with your other towns"],
	"sister_sell": ["began selling to your other towns", "began selling to your other towns"],
	"sister_none": ["stopped sending anything to your other towns", "stopped sending anything to your other towns"],
	"speaker": ["named a Speaker", "named %d Speakers"],
	"woods_rule": ["set a rule for the woods", "set rules for the woods"],
	"fields_rule": ["set a rule for the fields", "set rules for the fields"],
}

static func describe_acts(tally: Dictionary) -> Array[String]:
	var told: Array[String] = []
	for kind: String in ACTS:
		var times: int = int(tally.get(kind, 0))
		if times > 0:
			told.append(ACTS[kind][0] if times == 1 else (ACTS[kind][1] % times if str(ACTS[kind][1]).contains("%d") else ACTS[kind][1]))
	var orders: Array[String] = []
	for kind: String in tally:
		if kind.begins_with("commission_"):
			told.append("ordered a %s built" % BuildingTiers.get_display_name(kind.trim_prefix("commission_")).to_lower())
		elif kind.begins_with("order_") or kind.begins_with("ask_"):
			var good: String = GoodsNeedBucketHelper.get_good_display_name(kind.get_slice("_", 1) if kind.begins_with("ask_") else kind.trim_prefix("order_")).to_lower()
			if not orders.has(good):
				orders.append(good)
	if not orders.is_empty():
		told.append("asked families for " + " and ".join(orders))
	return told

static func write_letter(city: City, keeper: Household, answers: Dictionary) -> void:
	var tally: Dictionary = city.steward["tally"]
	var lines: Array[String] = []
	var acts: Array[String] = describe_acts(tally)
	lines.append("We %s." % "; ".join(acts) if not acts.is_empty() else "It was a quiet season. Nothing needed deciding.")
	var charge: String = str(city.steward["charge"])
	for question: String in get_quarrel(keeper, charge):
		var own: String = str(get_view(keeper)[question])
		if str(answers.get(question, own)) == own:
			lines.append("You asked otherwise, but we will %s. It is what we hold to." % WOULD[question][own])
		else:
			lines.append("We would rather %s. We do as you ask." % WOULD[question][own])
	for town: Dictionary in SisterTowns.get_towns(city):
		var deal: Dictionary = SisterTowns.get_deal(city, town["key"])
		if float(deal["sent"]) + float(deal["got"]) >= 1.0:
			lines.append("Of late, dues aside, we gave %s %d food's worth, and were given %d." % [town["name"], roundi(float(deal["sent"])), roundi(float(deal["got"]))])
	if Realm.is_held(city) and float(city.realm.get("paid", 0.0)) >= 1.0:
		lines.append("We paid you %d food's worth in dues." % roundi(float(city.realm["paid"])))
		city.realm["paid"] = 0.0
	var short: int = city.households.filter(func(h: Household) -> bool: return h.short_days_this_month > 0).size()
	var days: int = floori(TownRule.get_food_days(city))
	lines.append("There are %d of us, and food for %d days%s." % [city.get_total_population(), days, "" if short == 0 else "; %s went hungry this month" % TownPetitions.plural(short, "family", "families")])
	var letters: Array = city.steward["letters"]
	letters.append({"day": city.construction.day, "from": FamilyNames.get_full(city, keeper), "lines": lines})
	while letters.size() > EconomyBalance.STEWARD_LETTERS:
		letters.pop_front()
	city.steward["tally"] = {}

# --- For the player ----------------------------------------------------------------------------------------------------

# {"do": "appoint" ("id"), "charge" ("charge"), "dismiss" or one of KeeperClaims'} (main.apply_city_action).
static func act(city: City, option: Dictionary) -> void:
	if not is_on(city):
		return
	match str(option.get("do", "")):
		"appoint":
			appoint(city, city.get_household_by_id(int(option["id"])))
		"charge":
			set_charge(city, str(option["charge"]))
		"dismiss":
			dismiss(city)
		"keep":
			city.steward["news"] = ""
		_:
			KeeperClaims.act(city, str(option.get("do", "")))

static func button(text: String, what: Dictionary) -> Dictionary:
	return {"text": text, "action": {"action": "town_steward"}.merged(what)}

static func describe_view(household: Household) -> String:
	var view: Dictionary = get_view(household)
	if view.is_empty():
		return "It has no strong view of how a town should be run."
	var would: Array = view.keys().map(func(question: String) -> String: return WOULD[question][view[question]])
	return "It would %s." % "; ".join(would)

static func get_blocks(city: City) -> Array:
	if not is_on(city):
		return []
	var blocks: Array = [{"kind": "heading", "text": "Who keeps the town"}]
	if str(city.steward.get("news", "")) != "":
		blocks.append({"kind": "text", "text": str(city.steward["news"])})
	var keeper: Household = get_keeper(city)
	if keeper != null:
		var claim: Dictionary = KeeperClaims.get_claim_card(city)
		if not claim.is_empty():
			blocks.append({"kind": "card", "columns": 1}.merged(claim))
		blocks.append(get_keeper_card(city, keeper))
		if Realm.is_held(city):
			blocks.append(KeeperClaims.get_grant_card(city))
	else:
		blocks.append({"kind": "text", "text": "You do. You can give the town into a family's keeping: it will decide what you would, by its own lights, and write to you each season.", "muted": true})
		for candidate: Household in get_candidates(city):
			var opinion: Dictionary = count_opinion(city, candidate)
			blocks.append({"kind": "card", "title": FamilyNames.get_full(city, candidate), "lines": [describe_view(candidate), "%d would welcome it, %d would not." % [opinion["for"], opinion["against"]]], "buttons": [button("Give it the town", {"do": "appoint", "id": candidate.id})]})
	return blocks

# For the first page (SidebarOverviewPage.get_attention): families ask for another keeper, or the last who could is gone.
static func get_warnings(city: City) -> Array[Dictionary]:
	var claim: Dictionary = KeeperClaims.get_claim_card(city)
	if not claim.is_empty():
		return [{"priority": 84}.merged(claim)]
	if is_kept(city) or str(city.steward.get("news", "")) == "":
		return []
	return [{"priority": 72, "title": "No one keeps the town", "lines": [str(city.steward["news"]), "Until you send another family, what it asks waits for you."], "buttons": [{"text": "Choose a family", "action": {"action": "show_tab", "tab": "community"}}, button("Keep it yourself", {"do": "keep"})]}]

static func get_keeper_card(city: City, keeper: Household) -> Dictionary:
	var charge: String = str(city.steward["charge"])
	var lines: Array = [describe_view(keeper)]
	var quarrel: Array[String] = get_quarrel(keeper, charge)
	if not quarrel.is_empty():
		var loyalty: Dictionary = get_loyalty(city, keeper)
		var yields: bool = float(loyalty["score"]) >= 0.0
		var reasons: Array = FamilyInitiative.get_reasons(loyalty["terms"], yields, 2)
		lines.append("Your charge goes against what it holds to. It %s%s." % ["does as you ask" if yields else "goes its own way", "" if reasons.is_empty() else ": " + "; ".join(reasons)])
	var letters: Array = city.steward.get("letters", [])
	if not letters.is_empty():
		lines.append("Its last letter, %d days ago:" % (city.construction.day - int(letters.back()["day"])))
		lines.append_array(letters.back()["lines"])
	var buttons: Array = []
	for other: String in get_charges(city):
		if other != charge:
			buttons.append(button(CHARGE_NAMES[other], {"do": "charge", "charge": other}))
	buttons.append(button("Keep the town yourself", {"do": "dismiss"}))
	return {"kind": "card", "title": "%s keeps the town" % FamilyNames.get_full(city, keeper), "tag": CHARGE_NAMES[charge], "lines": lines, "buttons": buttons, "columns": 1, "muted": ["While it does, petitions and councils are its to answer. Taking the town back will hurt it, and those fond of it."]}
