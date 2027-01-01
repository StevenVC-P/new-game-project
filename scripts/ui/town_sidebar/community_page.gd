class_name SidebarCommunityPage
extends RefCounted

# How the player leads families who decide for themselves (docs/TOWN_UI.md): the town's lasting
# guiding wisdom (GuidingWisdom), the one priority the community puts first for now
# (CommunityPriority) and how families take each, the rule for the common stores, the customs forming,
# and who the town regards and who leads it (TownRegard). Each control says what it asks and what the town has recorded since; none
# promises what families will do, because they decide (TownInfluence, TownSocial).

const SP = preload("res://scripts/ui/town_sidebar/sidebar_painter.gd")

# What each priority asks, in the player's terms (CommunityPriority holds what it does).
const PRIORITY_ASKS: Dictionary = {
	CommunityPriority.NONE: "Families weigh only their own reasons.",
	CommunityPriority.FOOD: "Families choosing or improving their work lean toward food.",
	CommunityPriority.HOUSING: "Families give spare time and long days to home sites, and homes come first for builders and materials.",
	CommunityPriority.INVESTMENT: "Families on hand work lean toward improving it into proper workplaces, and toward making tools.",
	CommunityPriority.COOPERATION: "Families give spare time to neighbours' and the town's sites.",
}
# Button labels short enough for the narrowest sidebar; the card's tag gives the full name.
const SHORT_NAMES: Dictionary = {CommunityPriority.NONE: "None", CommunityPriority.FOOD: "Food", CommunityPriority.HOUSING: "Housing", CommunityPriority.INVESTMENT: "Investment", CommunityPriority.COOPERATION: "Cooperation"}
const SWAYED_NAMES: Dictionary = {"improve": "improvements", "help": "days of help", "long_days": "long days"}

static func build(context: Dictionary) -> Array:
	var city: City = context["city"]
	var blocks: Array = []
	if not city.influence.enabled and not city.social.enabled and TownCompact.is_set(city):
		# A town the player builds: only the tax and what the community gives back (owner, 2026-11-19).
		blocks.append({"kind": "heading", "text": "Shared resources"})
		blocks.append_array([get_compact_card(city), get_release_card(city), get_market_card(city)])
		blocks.append_array(SidebarWinterStores.get_blocks(city))
		blocks.append(get_treasury_card(city))
		return blocks
	if not city.influence.enabled and not city.social.enabled:
		blocks.append({"kind": "heading", "text": "Community"})
		blocks.append({"kind": "card", "title": "Classic rules", "lines": ["You assign work directly, and families make no choices of their own here."], "muted": ["Esc > Your town (or I) lets families lead: they choose their work, and this page holds the appeals, store rules, and leadership that guide them."]})
		return blocks
	blocks.append(SidebarPurpose.get_block(city, "community"))
	blocks.append_array(get_course(city))
	blocks.append_array(TownCharter.get_blocks(city))
	blocks.append_array(CitySay.get_blocks(city))
	blocks.append_array(CityBread.get_blocks(city))
	blocks.append_array(TownStalls.get_blocks(city))
	blocks.append_array(TownLaws.get_blocks(city))
	blocks.append_array(GreatWorks.get_blocks(city))
	# In a town someone keeps for the player, who keeps it and how it stands with them come first.
	var is_kept: bool = TownSteward.is_kept(city)
	blocks.append_array(Realm.get_blocks(city))
	blocks.append_array(TakenTown.get_own_blocks(city))
	if is_kept:
		blocks.append_array(TownSteward.get_blocks(city))
	if OwnNation.is_ruled(city) and TownBattle.is_on(city):
		blocks.append(OwnNation.get_card(city))
		blocks.append_array(TakenTown.get_blocks(city))
		blocks.append_array(ForeignAffairs.get_blocks(city))
	if TownPetitions.is_on(city):
		blocks.append({"kind": "heading", "text": "Standing answers"})
		blocks.append(get_policies(city))
	if WayOfLife.is_on(city):
		blocks.append({"kind": "heading", "text": "How the town lives"})
		blocks.append_array(TownLife.get_blocks(city))
		blocks.append(WayOfLife.get_card(city))
		blocks.append_array(LivedBy.get_blocks(city))
		blocks.append_array(TownMonuments.get_blocks(city))
		blocks.append_array(LandWays.get_blocks(city))
		blocks.append_array(LandCompanies.get_blocks(city))
		blocks.append_array(TownAges.get_blocks(city))
	if not is_kept:
		blocks.append_array(TownSteward.get_blocks(city))
	blocks.append_array(TownQuarters.get_blocks(city))
	blocks.append_array(DaughterTown.get_blocks(city))
	blocks.append_array(TownHalls.get_blocks(city))
	blocks.append_array(TownTenure.get_blocks(city))
	blocks.append_array(GreatFamilies.get_blocks(city))
	if city.influence.enabled:
		blocks.append_array(get_asks(city))
		blocks.append_array(get_stores(city))
	if TownBattle.is_on(city) and city.defense.has_map():
		blocks.append({"kind": "heading", "text": "Watch and militia"})
		blocks.append({"kind": "card", "title": "How this town fights", "lines": FightingTradition.get_lines(city) + WarCulture.get_lines(city), "muted": ["Families fight as they live. A way of fighting that shows itself for three years or fights earns a name."]})
		blocks.append(get_training_card(city))
		var own: Dictionary = OwnNation.get_card(city)
		if not own.is_empty() and not OwnNation.is_ruled(city):
			blocks.append(own)
		if NationArms.is_on(city):
			var news: String = str(city.nation.get("war_news", ""))
			blocks.append({"kind": "card", "title": "The town and the crown", "lines": [NationArms.describe_standing(city)] + ([news] if news != "" else []) + TownFront.get_lines(city) + NationArms.get_lines(NationPolicy.get_policy(city)), "muted": ["The nation makes these laws. How the town answers a summons is yours to decide."]})
	if city.social.enabled:
		blocks.append_array(get_customs(city))
		blocks.append_array(get_regard(city))
		blocks.append_array(get_gathering(city))
	return blocks

# The four things a council decides, on one screen at the top: what comes first, what families give, what they may
# draw, and what the town holds to. All the rest of the page is what follows from them.
static func get_course(city: City) -> Array:
	var blocks: Array = [{"kind": "heading", "text": "The town's course", "note": "yours to change"}]
	if city.influence.enabled:
		blocks.append_array(get_priorities(city))
		if GrowingMenus.is_open(city, GrowingMenus.SHARES):
			blocks.append(get_compact_card(city))
			if TownCommons.is_on(city):
				blocks.append(get_release_card(city))
	if city.social.enabled:
		blocks.append_array(get_wisdom(city))
	return blocks

# --- Watch and militia (MilitarySkill) ---------------------------------------------------------------------

static func get_training_card(city: City) -> Dictionary:
	var defense: TownDefense = city.defense
	var buttons: Array = []
	for stance: String in MilitarySkill.STANCES:
		buttons.append({"text": "Watch: %s" % ("no drill" if stance == MilitarySkill.NO_DRILL else stance), "toggle": true, "active": defense.drill == stance, "action": {"action": "train", "drill": stance}})
	buttons.append({"text": "Militia musters: %s" % ("on" if defense.musters else "off"), "toggle": true, "active": defense.musters, "action": {"action": "train", "musters": not defense.musters}})
	if NationCoin.is_on(city):
		buttons.append({"text": "Pay those who serve: %s" % ("yes" if defense.pays else "no"), "toggle": true, "active": defense.pays, "action": {"action": "train", "pays": not defense.pays}})
	var posts: int = defense.get_watch_posts_kept()
	var lines: Array = [MilitarySkill.describe_stance(defense.drill) if posts > 0 else "No family keeps a watch post, so there is no watch to drill."]
	lines.append("The %d militia families leave their work for the first %d days of each season." % [EconomyBalance.MILITIA_FAMILIES, EconomyBalance.MILITARY_MUSTER_DAYS] if defense.musters else "The militia does not muster in peace.")
	if defense.pays and NationCoin.is_on(city):
		lines.append("The community's chest pays %s to each who fights, and %s for a muster." % [NationCoin.name_amount(city, NationCoin.to_coins(city, EconomyBalance.WAR_PAY_FIGHT)), NationCoin.name_amount(city, NationCoin.to_coins(city, EconomyBalance.WAR_PAY_MUSTER))])
	for household: Household in city.households:
		if MilitarySkill.is_trained(household):
			lines.append("%s knows %s." % [city.get_household_label(household.id), MilitarySkill.describe(city, household)])
	return {"kind": "card", "title": "Training", "lines": lines.slice(0, 8), "buttons": buttons, "columns": 2, "muted": ["Drill uses up arrows and wears arms. Without arms, families only learn to hold a line. Hard-working and leisure-loving families resent musters they aren't paid for; peaceable ones resent them all."]}

# --- Policies (TownPolicies, POL1a) ---------------------------------------------------------------

# The section's expander and each rule's detail, opened by main.gd's "show_policies" (open_policies).
const POLICIES_ID: String = "community_policies"
const POLICY_DETAIL_PREFIX: String = "community_policy_"
const STATE_TAGS: Dictionary = {TownPolicies.ACTIVE: "active", TownPolicies.OFF: "not set", TownPolicies.SUSPENDED: "suspended", TownPolicies.PAUSED: "paused", TownPolicies.LOCKED: "locked"}

# Standing rules, settings the player comes back to when a council or a misfire says one may be
# wrong, so the whole section is one collapsed line until opened. Rows by tier: each rule's line, its
# state and last season's tally; its detail (steppers, suspend, its recent answers) under its own
# expander. Rules up for review come first. Locked tiers show the road ahead without asking anything;
# the Village by-laws, once unlocked, say whether the town has the meeting hall that keeps them.
static func get_policies(city: City) -> Dictionary:
	# The town's own saved choice (City.policies_enabled), off by default: the one control shown
	# while it is off.
	var on: bool = TownPolicies.is_on(city)
	var switch: Dictionary = {"kind": "card", "title": "Standing policies", "tag": "on" if on else "off", "lines": ["Settle kinds of petition by standing rules you set." if on else "Off: every petition comes to you. Turned on, you can settle kinds of petition by standing rules."], "columns": 2, "buttons": [
		{"text": "On", "toggle": true, "active": on, "action": {"action": "set_policies", "on": true}},
		{"text": "Off", "toggle": true, "active": not on, "action": {"action": "set_policies", "on": false}},
	]}
	if not on:
		return {"kind": "expander", "id": POLICIES_ID, "title": "Policies (off)", "blocks": [switch]}
	var active: int = 0
	for kind: String in TownPolicies.get_kinds():
		active += 1 if TownPolicies.get_state(city, kind) == TownPolicies.ACTIVE else 0
	var reviewing: Array[String] = TownPolicies.get_reviewing(city)
	var inner: Array = [switch, {"kind": "text", "text": "A standing answer to one kind of petition. It answers only while its conditions hold and brings you the rest, saying why. Families take its answers as yours.", "muted": true}]
	if not reviewing.is_empty():
		var names: Array[String] = []
		for kind: String in reviewing:
			names.append(str(TownPolicies.KIND_NAMES[kind]).to_lower())
		inner.append({"kind": "text", "text": "Up for review at this council: %s. Keep it, change it a step, or suspend it." % ", ".join(names), "tone": SP.TONE_CAUTION})
	var heed: Dictionary = TownPolicies.get_heed(city)
	inner.append({"kind": "text", "text": "Heed: families take the community's asks at %.1f times their pull, on average. Of the values they hold, %d%% are ones the founders held." % [float(heed["heed"]), roundi(100.0 * float(heed["founders_share"]))], "muted": true})
	for tier: String in TownPolicies.TIERS:
		if tier != TownPolicies.HAMLET and (not TownPolicies.KINDS.has(tier) or not TownPolicies.is_unlocked(city, tier)):
			var road: Array = TownPolicies.LOCKED_TIERS[tier]
			inner.append({"kind": "card", "title": TownPolicies.TIER_NAMES[tier], "tag": "locked", "lines": [road[0]], "muted": [road[1]]})
			continue
		inner.append({"kind": "text", "text": TownPolicies.TIER_NAMES[tier], "tone": SP.TONE_INFO})
		if tier == TownPolicies.VILLAGE:
			var hall: bool = TownPolicies.has_meeting_hall(city)
			var hall_line: Dictionary = {"kind": "text", "text": "By-laws are kept in the meeting hall: %s. They also let the Hamlet rules above take more conditions, a quota or a budget, and an answer when they don't hold." % ("the town has one" if hall else "the town has none yet, so by-laws pause; build one on the Planning page"), "muted": hall}
			if not hall:
				hall_line["tone"] = SP.TONE_CAUTION
			inner.append(hall_line)
		var kinds: Array = (TownPolicies.KINDS[tier] as Array).duplicate()
		kinds.sort_custom(func(a: String, b: String) -> bool: return reviewing.has(a) and not reviewing.has(b))
		for kind: String in kinds:
			inner.append_array(get_policy_row(city, kind))
	var title: String = "Policies (%d active%s)" % [active, ", %d to review" % reviewing.size() if not reviewing.is_empty() else ""]
	if not TownPolicies.is_unlocked(city, TownPolicies.HAMLET):
		title = "Policies (from Hamlet)"
	return {"kind": "expander", "id": POLICIES_ID, "title": title, "blocks": inner}

static func get_policy_row(city: City, kind: String) -> Array:
	var state: String = TownPolicies.get_state(city, kind)
	var rule: Dictionary = city.policies.get(kind, {})
	var review: String = str(rule.get("review", ""))
	var lines: Array = [TownPolicies.describe_rule(city, kind) if not rule.is_empty() else "Not set: every petition of this kind comes to you."]
	var muted: Array = []
	match state:
		TownPolicies.LOCKED:
			return [{"kind": "card", "title": TownPolicies.KIND_NAMES[kind], "tag": "locked", "lines": ["Unlocks when every family is housed and the camp becomes a hamlet."]}]
		TownPolicies.PAUSED:
			muted.append("Paused: it needs %s, and its petitions come to you until there is one." % TownPolicies.get_missing_institution(city, kind))
	var tally: Dictionary = TownPolicies.get_tally(city, kind)
	muted.append("Last season: yes %d, no %d, passed to you %d, misfires %d." % [int(tally["yes"]), int(tally["no"]), int(tally["passed"]), int(tally["misfires"])])
	if review != "":
		muted.append("Misfire: %s." % review)
	var tag: String = "to review" if bool(rule.get("reviewing", false)) else str(STATE_TAGS[state])
	if state != TownPolicies.OFF and TownPolicies.get_tier(kind) == TownPolicies.HAMLET and TownPolicies.is_bylaw(city, kind):
		tag += ", by-law"
	var tone: String = SP.TONE_CAUTION if review != "" or state == TownPolicies.PAUSED else (SP.TONE_GOOD if state == TownPolicies.ACTIVE else "")
	var row: Dictionary = {"kind": "card", "title": TownPolicies.KIND_NAMES[kind], "tag": tag, "lines": lines, "muted": muted}
	if tone != "":
		row["tone"] = tone
	return [row, {"kind": "expander", "id": POLICY_DETAIL_PREFIX + kind, "title": "Change the %s" % TownPolicies.RULE_NAMES[kind] if not rule.is_empty() else "Set a %s" % TownPolicies.RULE_NAMES[kind], "blocks": get_policy_detail(city, kind)}]

# A rule's detail: each condition with its steppers (and, from Village, dropping it), the quota or
# budget, what it does when they don't hold, adding conditions, suspend and remove; then its answers.
static func get_policy_detail(city: City, kind: String) -> Array:
	var rule: Dictionary = city.policies.get(kind, {})
	var village: bool = TownPolicies.is_unlocked(city, TownPolicies.VILLAGE)
	if rule.is_empty():
		var note: String = "A by-law, kept in the meeting hall; what it doesn't decide comes to you." if TownPolicies.get_tier(kind) == TownPolicies.VILLAGE else "A Hamlet rule only says yes; what it doesn't decide comes to you."
		return [{"kind": "card", "title": "A %s" % TownPolicies.RULE_NAMES[kind], "lines": ["It would start as: " + TownPolicies.describe_rule(city, kind) + "."], "muted": [note], "buttons": [{"text": "Set this rule", "action": policy_action(kind, "set")}]}]
	var conditions: Dictionary = rule.get("conditions", {})
	var first: String = TownPolicies.get_readings(kind, city)[0]
	var lines: Array = []
	var buttons: Array = []
	if str(rule.get("review", "")) != "":
		buttons.append({"text": "Keep it as it is", "action": policy_action(kind, "keep")})
	for reading: String in TownPolicies.get_readings(kind, city):
		if not conditions.has(reading):
			continue
		var value: int = int(conditions[reading])
		var text: String = TownPolicies.describe_condition(kind, reading, value)
		lines.append(text.left(1).to_upper() + text.substr(1) + (" (now %d)." % floori(TownPolicies.get_reading_now(city, kind)) if reading == "days" and kind != TownPetitions.CALLING else "."))
		buttons.append_array(get_steppers(kind, reading, value, TownPolicies.get_steps(reading)))
		if village and reading != first:
			buttons.append({"text": "Drop: %s" % TownPolicies.READING_NAMES[reading], "action": policy_action(kind, "drop", 0, reading)})
	for extra: String in TownPolicies.get_extras(kind):
		var value: int = TownPolicies.get_setting(city, kind, extra)
		if value < 0:
			continue
		if extra == TownPolicies.QUOTA:
			lines.append("Quota: %d a year; welcomed by rule this year %d." % [value, TownPolicies.get_quota_taken(city, rule)])
		else:
			lines.append("Budget: %d days of the town's eating a season (%d food); given this season %d." % [value, TownPolicies.get_budget_food(city, rule), TownPolicies.get_budget_spent(city, rule)])
		buttons.append_array(get_steppers(kind, extra, value, TownPolicies.get_steps(extra)))
		buttons.append({"text": "Drop the %s" % TownPolicies.READING_NAMES[extra], "action": policy_action(kind, "drop", 0, extra)})
	var otherwise: String = str(rule.get("otherwise", TownPolicies.ASK))
	lines.append("When it doesn't hold: %s." % ("bring it to me" if otherwise == TownPolicies.ASK else TownPolicies.OTHERWISE_NAMES[kind]))
	var muted: Array = ["Changes take effect at once."]
	if village:
		for reading: String in TownPolicies.get_readings(kind, city):
			if not conditions.has(reading):
				buttons.append({"text": "Add: %s" % TownPolicies.READING_NAMES[reading], "action": policy_action(kind, "add", 0, reading)})
		for extra: String in TownPolicies.get_extras(kind):
			if TownPolicies.get_setting(city, kind, extra) < 0:
				buttons.append({"text": "Add a %s" % TownPolicies.READING_NAMES[extra], "action": policy_action(kind, "add", 0, extra)})
		var other: String = TownPetitions.ANSWERS[kind][1]
		buttons.append({"text": "Else ask me", "toggle": true, "active": otherwise == TownPolicies.ASK, "action": {"action": "policy", "kind": kind, "change": "otherwise", "to": TownPolicies.ASK}})
		buttons.append({"text": "Else %s" % TownPolicies.OTHERWISE_NAMES[kind], "toggle": true, "active": otherwise == other, "action": {"action": "policy", "kind": kind, "change": "otherwise", "to": other}})
		if TownPolicies.is_bylaw(city, kind):
			muted.append("A by-law: it pauses while the town has no meeting hall%s." % (", and its budget needs a storehouse" if TownPolicies.get_setting(city, kind, TownPolicies.BUDGET) >= 0 else ""))
	else:
		muted.append("From Village with a meeting hall: more conditions and an answer when they don't hold%s." % (", and a quota" if kind == TownPetitions.NEWCOMER else (", and a budget" if kind == TownPetitions.RELIEF else "")))
	buttons.append({"text": "Resume" if bool(rule.get("suspended", false)) else "Suspend", "action": policy_action(kind, "resume" if bool(rule.get("suspended", false)) else "suspend")})
	buttons.append({"text": "Remove the rule", "action": policy_action(kind, "remove")})
	var history: Array[String] = TownPolicies.get_history_lines(city, kind)
	var blocks: Array = [{"kind": "card", "title": TownPolicies.describe_rule(city, kind), "lines": lines, "muted": muted, "buttons": buttons, "columns": 2}]
	if history.is_empty():
		blocks.append({"kind": "text", "text": "No answers in the last two seasons.", "muted": true})
	for line: String in history:
		blocks.append({"kind": "text", "text": line, "muted": true})
	return blocks

# Fewer and more for a reading with steps; nothing for a yes-or-no one (a single step).
static func get_steppers(kind: String, reading: String, value: int, steps: Array) -> Array:
	if steps.size() <= 1:
		return []
	var name: String = str(TownPolicies.READING_NAMES[reading])
	var fewer: String = "Fewer days" if reading == "days" else "%s -" % (name.left(1).to_upper() + name.substr(1))
	var more: String = "More days" if reading == "days" else "%s +" % (name.left(1).to_upper() + name.substr(1))
	return [
		{"text": fewer, "action": policy_action(kind, "step", -1, reading), "enabled": value > int(steps[0])},
		{"text": more, "action": policy_action(kind, "step", 1, reading), "enabled": value < int(steps[steps.size() - 1])},
	]

static func policy_action(kind: String, change: String, steps: int = 0, reading: String = "") -> Dictionary:
	var action: Dictionary = {"action": "policy", "kind": kind, "change": change, "steps": steps}
	if reading != "":
		action["reading"] = reading
	return action

# main.gd's "show_policies" (from the council card, a passed-up petition or a misfire notice): the
# Community page with the Policies section open at the rule asked for, or at the rules up for review.
static func open_policies(sidebar: TownSidebar, city: City, data: Dictionary) -> void:
	sidebar.show_tab(TownSidebar.TAB_COMMUNITY)
	GrowingMenus.open(city, GrowingMenus.RULES)
	sidebar.expanded[POLICIES_ID] = true
	var kinds: Array[String] = []
	if data.has("kind"):
		kinds.append(str(data["kind"]))
	elif bool(data.get("review", false)):
		kinds = TownPolicies.get_reviewing(city)
	for kind: String in kinds:
		sidebar.expanded[POLICY_DETAIL_PREFIX + kind] = true
	sidebar.reveal(POLICIES_ID)

# The community's asks (FocusedAppeal; docs/PLAYER_AUTHORITY_INVESTIGATION.md): each standing ask,
# who raised it, how many families it still waits for and who has answered, with buttons to ask for
# one family more or take it back; then the work the player may ask for.
static func get_asks(city: City) -> Array:
	var gathering: bool = FocusedAppeal.is_gathering_view(city)
	var blocks: Array = [{"kind": "heading", "text": "What the community asks"}]
	if gathering:
		blocks.append({"kind": "text", "text": "Families learn what the town needs from what the gathering asks. It meets once a month and asks for what everyone can see the town lacks; you can ask before a need shows, ask for more, or have it leave an ask. An ask ends once enough families have answered it.", "muted": true})
	else:
		blocks.append({"kind": "text", "text": "An ask draws families toward one kind of work until enough have taken it up.", "muted": true})
	var standing: Array[String] = []
	for good: String in city.influence.appeals.keys():
		if FocusedAppeal.is_active(city, good):
			standing.append(good)
	standing.sort()
	for good: String in standing:
		var appeal: Dictionary = city.influence.appeals[good]
		var name: String = GoodsNeedBucketHelper.get_good_display_name(good)
		var buttons: Array = []
		if FocusedAppeal.get_remaining(city, good) < FocusedAppeal.MAX_WANTED:
			buttons.append({"text": "One more family", "action": {"action": "ask_more", "good": good}})
		buttons.append({"text": "Withdraw", "action": {"action": "withdraw_ask", "good": good}})
		var muted: Array = []
		if gathering and not FocusedAppeal.is_by_player(appeal):
			muted.append("Withdrawn, the gathering leaves it for %d days." % FocusedAppeal.SET_ASIDE_DAYS)
		var weight: float = float(appeal.get("weight", FocusedAppeal.NEED_WEIGHT))
		var tone: String = SP.TONE_ALERT if gathering and weight >= FocusedAppeal.URGENT_WEIGHT else SP.TONE_INFO
		blocks.append({"kind": "card", "title": name, "tag": "your ask" if FocusedAppeal.is_by_player(appeal) else "the gathering's", "tone": tone, "lines": FocusedAppeal.describe(city, good), "muted": muted, "buttons": buttons, "columns": 2})
	var asks: Array = []
	for good: String in FocusedAppeal.get_askable(city):
		if standing.has(good):
			continue
		asks.append({"text": GoodsNeedBucketHelper.get_good_display_name(good), "action": {"action": "ask_more", "good": good}})
	if not asks.is_empty():
		var lines: Array = ["Ask for a family to take up work making it. Families answer by their own reasons, skill and land; none is bound to."]
		var set_aside: Array[String] = []
		for good: String in city.influence.asks_set_aside.keys():
			if city.construction.day - int(city.influence.asks_set_aside[good]) < FocusedAppeal.SET_ASIDE_DAYS:
				set_aside.append(GoodsNeedBucketHelper.get_good_display_name(good).to_lower())
		var muted: Array = []
		if gathering and not set_aside.is_empty():
			muted.append("The gathering leaves, at your word: " + ", ".join(set_aside) + ".")
		blocks.append({"kind": "card", "title": "Ask for work", "lines": lines, "muted": muted, "buttons": asks, "columns": 2})
	if gathering:
		blocks.append({"kind": "text", "text": "Asks raised by the gathering so far: %d; answered: %d." % [city.influence.asks_raised, city.influence.appeals_answered], "muted": true})
	return blocks

static func get_priorities(city: City) -> Array:
	var influence: TownInfluence = city.influence
	var current: String = influence.priority
	var blocks: Array = []
	var buttons: Array = []
	for priority: String in [CommunityPriority.NONE] + CommunityPriority.ALL:
		buttons.append({"text": SHORT_NAMES[priority], "toggle": true, "active": priority == current, "action": {"action": "set_priority", "priority": priority}, "detail": PRIORITY_ASKS[priority]})
	var muted: Array = []
	var changes: int = city.social.get_recent_policy_changes() if city.social.enabled else 0
	if changes > 0:
		muted.append("Changed %d time%s in the last %d days; families lose trust in a gathering that changes its mind %d times." % [changes, "" if changes == 1 else "s", TownSocial.POLICY_WINDOW_DAYS, TownSocial.MANY_CHANGES])
	var asks_text: Array = [PRIORITY_ASKS[current]]
	if FocusedAppeal.is_gathering_view(city) and current in [CommunityPriority.FOOD, CommunityPriority.INVESTMENT]:
		asks_text.append("Families choosing their work answer the community's asks above; the priority leans only on improving work.")
	blocks.append({"kind": "card", "title": "What the community puts first", "tag": CommunityPriority.get_display_name(current).to_lower(), "lines": asks_text, "muted": muted, "buttons": buttons, "columns": 2, "tone": SP.TONE_CAUTION if changes >= TownSocial.MANY_CHANGES - 1 else ""})
	var earlier: Array[String] = influence.get_earlier_asks()
	if not earlier.is_empty():
		var names: Array[String] = []
		for activity: String in earlier:
			names.append(TownInfluence.get_activity_name(activity))
		blocks.append({"kind": "text", "text": "Asks from before the community priority still stand (%s). Choosing a priority, or none, replaces them." % ", ".join(names), "tone": SP.TONE_CAUTION})

	var warnings: Array[String] = CommunityPriority.get_warnings(city, current, influence.store_rule)
	if not warnings.is_empty():
		blocks.append({"kind": "card", "title": "Before you lean on it", "tone": SP.TONE_CAUTION, "lines": warnings, "muted": ["Warnings only: families still decide, and nothing stops a choice."]})

	if current != CommunityPriority.NONE:
		blocks.append(get_backing_card(city, current))
		var views: Array = []
		for view: Dictionary in CommunityPriority.get_views(city, current):
			var reasons: Array = view["reasons"]
			var line: Dictionary = {"kind": "text", "text": "%s %s%s" % [city.get_household_label((view["household"] as Household).id), view["stance"], ": " + "; ".join(reasons.slice(0, 3)) if not reasons.is_empty() else ""], "muted": view["stance"] == CommunityPriority.INDIFFERENT}
			if view["stance"] == CommunityPriority.OPPOSES:
				line["tone"] = SP.TONE_CAUTION
			views.append(line)
		blocks.append({"kind": "expander", "id": "community_views", "title": "How each family sees it (%d)" % views.size(), "blocks": views})

	var others: Array = []
	for priority: String in CommunityPriority.ALL:
		if priority == current:
			continue
		var other_warnings: Array[String] = CommunityPriority.get_warnings(city, priority, influence.store_rule)
		others.append({"kind": "text", "text": "%s: backed %d%%%s" % [CommunityPriority.get_display_name(priority), roundi(CommunityPriority.get_backing(city, priority) * 100.0), "; " + other_warnings[0] if not other_warnings.is_empty() else ""], "muted": true})
	blocks.append({"kind": "expander", "id": "community_other_priorities", "title": "How the town would take the others", "blocks": others})
	return blocks

# The town's backing for its priority, families' stances, and what the priority has tipped.
static func get_backing_card(city: City, priority: String) -> Dictionary:
	var counts: Dictionary = {CommunityPriority.SUPPORTS: 0, CommunityPriority.INDIFFERENT: 0, CommunityPriority.OPPOSES: 0}
	for view: Dictionary in CommunityPriority.get_views(city, priority):
		counts[view["stance"]] = int(counts[view["stance"]]) + 1
	# Worked out afresh: the weekly figure families act on (get_town_backing) is cached on the town,
	# and a page must not set it.
	var backing: float = CommunityPriority.get_backing(city, priority)
	var lines: Array = ["For it: %d. Don't much mind: %d. Against: %d." % [counts[CommunityPriority.SUPPORTS], counts[CommunityPriority.INDIFFERENT], counts[CommunityPriority.OPPOSES]]]
	lines.append("What the town backs pulls on time families give freely, never on their choice of work.")
	var tipped: Array[String] = []
	for decision: String in SWAYED_NAMES.keys():
		var count: int = int(city.influence.swayed.get("%s:%s" % [priority, decision], 0))
		if count > 0:
			tipped.append("%d %s" % [count, SWAYED_NAMES[decision]])
	var muted: Array = ["Respected voices count double."]
	muted.append("Decisions it has tipped so far: " + (", ".join(tipped) if not tipped.is_empty() else "none yet"))
	var tone: String = SP.TONE_GOOD if backing >= 0.6 else SP.TONE_CAUTION if backing < 0.4 else SP.TONE_INFO
	return {"kind": "card", "title": "How the town takes it", "tag": "backed %d%%" % roundi(backing * 100.0), "tone": tone, "lines": lines, "muted": muted}

static func get_stores(city: City) -> Array:
	var influence: TownInfluence = city.influence
	var priorities: bool = influence.store_rule == TownInfluence.RULE_PRIORITIES
	var reserve: Dictionary = influence.get_protected_reserve()
	var reserve_parts: Array[String] = []
	for material: String in reserve.keys():
		reserve_parts.append("%d %s" % [int(reserve[material]), material])
	var lines: Array = ["Only families' projects that serve the community's priority may draw on the stores; the rest wait." if priorities else "Families' own projects may draw on the stores above what is kept back, whatever the priority."]
	var muted: Array = ["Always kept back from families' projects: " + ", ".join(reserve_parts) + ".", "Times a family's improvement was held back by the stores: %d" % influence.held_back_by_stores]
	return [
		{"kind": "heading", "text": "Shared resources"},
	] + ([get_commons_card(city), get_market_card(city)] if TownCommons.is_on(city) else []) + SidebarWinterStores.get_blocks(city) + [
		get_treasury_card(city),
		{"kind": "card", "title": "Common stores", "tag": "priorities first" if priorities else "open", "lines": lines, "muted": muted, "columns": 2, "buttons": [
			{"text": "Open", "toggle": true, "active": not priorities, "action": {"action": "set_store_rule", "rule": TownInfluence.RULE_OPEN}},
			{"text": "Priorities first", "toggle": true, "active": priorities, "action": {"action": "set_store_rule", "rule": TownInfluence.RULE_PRIORITIES}},
		]},
	]

static func name_held(city: City, good: String) -> String:
	return NationTrade.name_good(city, good) if ForeignCoin.is_foreign(good) else good.replace("_", " ")

# Whose the goods in the store are (TownLedger), read-only: the community's, families' own, and
# what building sites still wait for.
static func get_treasury_card(city: City) -> Dictionary:
	var community: Array[String] = []
	var own: Array[String] = []
	for good: String in TownLedger.get_shown_goods(city):
		var held: int = TownLedger.get_community(city, good)
		if held > 0:
			community.append("%d %s" % [held, name_held(city, good)])
		var families: int = TownLedger.get_shares_total(city, good)
		if families > 0:
			own.append("%d %s" % [families, name_held(city, good)])
	var waiting: Dictionary = {}
	for project: ConstructionProject in city.construction.projects:
		var remaining: Dictionary = project.get_remaining_materials()
		for good: String in remaining.keys():
			waiting[good] = int(waiting.get(good, 0)) + int(remaining[good])
	var waiting_parts: Array[String] = []
	for good: String in waiting.keys():
		if int(waiting[good]) > 0:
			waiting_parts.append("%d %s" % [int(waiting[good]), good.replace("_", " ")])
	var lines: Array = ["The community's: " + (", ".join(community) if not community.is_empty() else "nothing")]
	var muted: Array = []
	if not TownCompact.is_set(city):
		muted.append("Everything families make goes to the common store; no family holds goods of its own.")
	else:
		lines.append("Families' own: " + (", ".join(own) if not own.is_empty() else "nothing yet"))
		var given: int = 0
		for good: String in city.compact_given.keys():
			given += int(city.compact_given[good])
		muted.append("Given by families beyond the compact: %d goods" % given)
	muted.append("Building sites still wait for: " + (", ".join(waiting_parts) if not waiting_parts.is_empty() else "nothing"))
	return {"kind": "card", "title": "Treasury", "tag": "pooled" if not TownCompact.is_set(city) else "", "lines": lines, "muted": muted}

# The market day (TownMarket), read-only: what changed hands last month and at what price in food.
static func get_market_card(city: City) -> Dictionary:
	var lines: Array = []
	var goods: Array = city.market_last.keys()
	goods.sort()
	for good: String in goods:
		var deal: Dictionary = city.market_last[good]
		var line: String = "%s (%d traded)" % [describe_rate(float(deal["price"]), GoodsNeedBucketHelper.get_good_display_name(good).to_lower()), int(deal["units"])]
		lines.append(line)
	if lines.is_empty():
		lines.append("Nothing changed hands at the last market day.")
	if NationCoin.is_on(city):
		lines.append_array(get_coin_lines(city))
	var muted: Array = [("Each family looks for its best deal, in coin, food or goods; prices follow what the town wants and has." if NationCoin.is_on(city) else "Families trade what they hold beyond their own needs, paying in food; prices follow what the town wants and has."), "Sold for food on hungry days: %d goods." % city.market_emergency_sales]
	return {"kind": "card", "title": "Market day", "lines": lines, "muted": muted}

# The nation's coin here (NationCoin): how the last market day was paid.
static func get_coin_lines(city: City) -> Array:
	var month: Dictionary = city.nation["month"]
	var ways: Array[String] = []
	for way: Array in [["coin", "for coin"], ["food", "for food"], ["goods", "goods for goods"], ["foreign", "for foreign coin"], ["changed", "money for money"]]:
		if int(month.get(way[0], 0)) > 0:
			ways.append("%d %s" % [int(month[way[0]]), way[1]])
	return [] if ways.is_empty() else ["Deals: " + ", ".join(ways) + "."]

# The nation the town belongs to and its coin, whose worth follows supply and demand like any good's.
static func get_nation_card(city: City) -> Dictionary:
	var nation: Dictionary = city.nation
	var lines: Array = [
		"%s: worth %s food each." % [str(nation["many"]).capitalize(), String.num(NationCoin.get_value(city), 2)],
		"Families hold %d and want %d; the community holds %d." % [int(nation["held"]), int(nation["wanted"]), TownLedger.get_community(city, NationCoin.COIN)],
	]
	return {"kind": "card", "title": str(nation["name"]), "tag": "your nation", "lines": lines, "muted": ["Coins grow dearer when families want more than there are. The nation strikes the coin; you decide only for this town." if not OwnNation.is_ruled(city) else "Coins grow dearer when families want more than there are. How much is struck, and its weight, are laws of yours."]}

# A price in food per unit as families would say it: "2 food for 1 wood", "1 food for 2 wool".
# The fewest units of the good (up to 4) whose price in whole food is within a tenth of it.
static func describe_rate(price: float, good: String) -> String:
	for units: int in range(1, 5):
		var food: int = roundi(price * float(units))
		if food >= 1 and absf(float(food) / float(units) - price) <= 0.1 * price:
			return "%d food for %d %s" % [food, units, good]
	return "%d food for 1 %s" % [maxi(1, roundi(price)), good]

# The commons' rules (TownCommons): how many days of food the table keeps back for families in
# danger, and whether the community grants part of its surplus to families each month.
static func get_commons_card(city: City) -> Dictionary:
	var lines: Array = [
		"The table keeps back %d days of food for families in danger." % city.commons_reserve_days if city.commons_reserve_days > 0 else "The table feeds every family from all the community's food.",
		"Grants: %s." % str(TownCommons.GRANT_NAMES[city.commons_grants]).to_lower(),
	]
	var buttons: Array = []
	for days: int in EconomyBalance.COMMONS_RESERVE_STEPS:
		buttons.append({"text": "Keep %d days" % days if days > 0 else "No reserve", "toggle": true, "active": city.commons_reserve_days == days, "action": {"action": "set_commons_reserve", "days": days}})
	for rule: String in TownCommons.GRANT_RULES:
		buttons.append({"text": TownCommons.GRANT_NAMES[rule], "toggle": true, "active": city.commons_grants == rule, "action": {"action": "set_commons_grants", "rule": rule}})
	var granted: int = 0
	for good: String in city.commons_granted.keys():
		granted += int(city.commons_granted[good])
	var muted: Array = [
		"Hungry families ask the families they know; %d times so far, %d food given." % [city.commons_help_asked, roundi(city.commons_help_given)],
		"Granted to families so far: %d goods. Families judge whether grants are fair." % granted,
	]
	buttons.append({"text": "Relief work: %s" % ("on" if city.commons_relief else "off"), "toggle": true, "active": city.commons_relief, "action": {"action": "set_commons_relief", "on": not city.commons_relief}})
	if city.commons_relief:
		lines.append("Families in need earn %d food a day from the commons for spare time on the town's sites." % EconomyBalance.RELIEF_FOOD_PER_DAY)
		muted.append("Relief paid so far: %d food for %d days of work." % [city.commons_relief_paid, city.commons_relief_days])
	var tone: String = ""
	if TownCommons.get_reserve(city) > 0 and TownLedger.get_community(city, "food") <= TownCommons.get_reserve(city):
		lines.append("The commons holds no more than the reserve: the table feeds only families in danger, and others go short first.")
		tone = SP.TONE_CAUTION
	return {"kind": "card", "title": "The commons", "lines": lines, "muted": muted, "buttons": buttons, "columns": 2, "tone": tone}

# Giving back (TownRelease): how much of the community's goods families may draw on, and how the
# families draw by their values.
static func get_release_card(city: City) -> Dictionary:
	var percent: int = roundi(TownRelease.get_release(city) * 100.0)
	var lines: Array = ["Families may take from the common store: %s." % ("all of it" if percent >= 100 else "%d%% of it" % percent)]
	lines.append("Allow less, and more is kept for families in danger." if percent >= 100 else "The rest feeds, warms and builds only for families in danger.")
	var counts: Dictionary = {TownRelease.HOARDS: 0, TownRelease.ORDINARY: 0, TownRelease.PROUD: 0}
	var humbled: int = 0
	for household: Household in city.households:
		var stance: String = TownRelease.get_stance(city, household)
		counts[stance] = int(counts[stance]) + 1
		humbled += 1 if household.humbled_months > 0 else 0
	var muted: Array = [
		"%d famil%s from the store before using their own, %d use their own first, and %d are too proud to take unless they must." % [counts[TownRelease.HOARDS], "y takes" if counts[TownRelease.HOARDS] == 1 else "ies take", counts[TownRelease.ORDINARY], counts[TownRelease.PROUD]],
	]
	if humbled > 0:
		muted.append("Having to take shames the proud: %d humbled now." % humbled)
	var buttons: Array = [
		{"text": "Allow less", "action": {"action": "change_release", "steps": -1}},
	]
	if percent < 100:
		buttons.append({"text": "Allow more", "action": {"action": "change_release", "steps": 1}})
	return {"kind": "card", "title": "What families may take", "tag": "%d%%" % percent, "lines": lines, "muted": muted, "buttons": buttons, "columns": 2}

# The founding compact (TownCompact): what share of each kind of work families give the community.
# The player may change it; families keep the rest as their own.
static func get_compact_card(city: City) -> Dictionary:
	var lines: Array = []
	if not TownCompact.is_set(city):
		lines.append("This town pools everything: all work goes to the common store (a town from before the compact). Setting a rate starts a compact.")
	lines.append("Of what each family makes, this much goes to the common store:")
	var steppers: Array = []
	for category: String in TownCompact.CATEGORIES:
		var change: Dictionary = {"action": "change_compact_rate", "category": category}
		steppers.append({"label": TownCompact.CATEGORY_NAMES[category], "value": "%d%%" % roundi(TownCompact.get_category_rate(city, category) * 100.0), "less": change.merged({"steps": -1}), "more": change.merged({"steps": 1})})
	var buttons: Array = []
	var preset: String = TownCompact.get_preset(city)
	for preset_name: String in EconomyBalance.COMPACT_PRESETS.keys():
		buttons.append({"text": "%s: %d%% of everything" % [TownCompact.PRESET_NAMES[preset_name], roundi(float(EconomyBalance.COMPACT_PRESETS[preset_name]) * 100.0)], "toggle": true, "active": preset == preset_name, "action": {"action": "set_compact_preset", "preset": preset_name}})
	var muted: Array = ["An agreement among the families: what they keep is theirs to eat, warm, build and work from, and some give more than it asks."]
	return {"kind": "card", "title": "What families give", "tag": TownCompact.PRESET_NAMES.get(preset, "mixed").to_lower() if TownCompact.is_set(city) else "pooled", "lines": lines, "steppers": steppers, "muted": muted, "buttons": buttons}

# The town's guiding wisdom (GuidingWisdom): the leader's title and slots, each wisdom held with
# what families have done about it and the qualities appearing, and the wisdoms that may still be
# chosen. Nothing here promises an outcome: families decide, and what they come to value follows
# from what they did.
static func get_wisdom(city: City) -> Array:
	var social: TownSocial = city.social
	var slots: int = GuidingWisdom.get_slots(city)
	var title: String = GuidingWisdom.get_title(city)
	var blocks: Array = [{"kind": "heading", "text": "Guiding wisdom", "note": "%d of %d chosen" % [social.wisdoms.size(), slots]}]
	blocks.append({"kind": "text", "text": "What the community holds to over generations. Families answer it by their own lights: those who live by it, and those who go their own way, both come to value things through what they do.", "muted": true})
	for wisdom: String in social.wisdoms:
		blocks.append(get_wisdom_card(city, wisdom, true))
		blocks.append(get_views_expander(city, wisdom))
	var open: int = slots - social.wisdoms.size()
	var others: Array = []
	for wisdom: String in GuidingWisdom.ALL:
		if not social.wisdoms.has(wisdom):
			others.append(get_wisdom_card(city, wisdom, false, open > 0))
	if open > 0:
		blocks.append({"kind": "text", "text": "As its %s you may choose %d%s. A wisdom chosen stays." % [title, open, " more" if not social.wisdoms.is_empty() else ""], "tone": SP.TONE_INFO})
		blocks.append({"kind": "expander", "id": "community_open_wisdoms", "title": "Choose a wisdom (%d to read)" % others.size(), "blocks": others})
	else:
		if title == GuidingWisdom.EXPEDITION_LEADER:
			blocks.append({"kind": "text", "text": "When the town becomes a village, its leader is an Elder and may hold a third.", "muted": true})
		blocks.append({"kind": "expander", "id": "community_other_wisdoms", "title": "Other wisdoms", "blocks": others})
	return blocks

static func get_wisdom_card(city: City, wisdom: String, held: bool, choosable: bool = false) -> Dictionary:
	var counts: Dictionary = {GuidingWisdom.SUPPORTS: 0, GuidingWisdom.INDIFFERENT: 0, GuidingWisdom.RESERVED: 0}
	for household: Household in city.households:
		counts[GuidingWisdom.get_view(household, wisdom)["stance"]] += 1
	var muted: Array = ["For it: %d. Don't much mind: %d. With reservations: %d." % [counts[GuidingWisdom.SUPPORTS], counts[GuidingWisdom.INDIFFERENT], counts[GuidingWisdom.RESERVED]]]
	var card: Dictionary = {"kind": "card", "title": GuidingWisdom.NAMES[wisdom], "lines": [GuidingWisdom.MEANINGS[wisdom]], "muted": muted}
	if held:
		card["tag"] = "held"
		card["tone"] = SP.TONE_GOOD
		var record: Dictionary = city.social.wisdom_record.get(wisdom, {})
		muted.append("Families' choices it concerns: kept to it %d times, went their own way %d." % [int(record.get("followed", 0)), int(record.get("declined", 0))])
		if int(record.get("lived", 0)) + int(record.get("own_way", 0)) > 0:
			muted.append("Seasons families took a lesson from: living by it %d, going their own way %d." % [int(record.get("lived", 0)), int(record.get("own_way", 0))])
		var growing: Array[String] = []
		var counter: Array[String] = []
		var qualities: Dictionary = GuidingWisdom.get_qualities(city, wisdom)
		for value_id: String in qualities.keys():
			var entry: Dictionary = qualities[value_id]
			var words: String = "%s %d%s" % [HouseholdCharacter.get_value_name(value_id), int(entry["holders"]), " (+%d)" % int(entry["grown"]) if int(entry["grown"]) > 0 else ""]
			(growing if (GuidingWisdom.QUALITIES[wisdom] as Array).has(value_id) else counter).append(words)
		muted.append("Families holding what it tends to grow: " + ", ".join(growing) + "; and what resisting it tends to grow: " + ", ".join(counter) + ". (+n: grown since it was chosen)")
	elif choosable:
		card["buttons"] = [{"text": "Choose", "action": {"action": "choose_wisdom", "wisdom": wisdom}}]
	return card

static func get_views_expander(city: City, wisdom: String) -> Dictionary:
	var lines: Array = []
	for household: Household in city.households:
		var view: Dictionary = GuidingWisdom.get_view(household, wisdom)
		var reasons: Array = FamilyInitiative.get_reasons(view["terms"], view["stance"] != GuidingWisdom.RESERVED and float(view["score"]) > 0.0, 2)
		var line: Dictionary = {"kind": "text", "text": "%s %s%s" % [city.get_household_label(household.id), view["stance"], ": " + "; ".join(reasons) if not reasons.is_empty() else ""], "muted": view["stance"] == GuidingWisdom.INDIFFERENT}
		if view["stance"] == GuidingWisdom.RESERVED:
			line["tone"] = SP.TONE_CAUTION
		lines.append(line)
	return {"kind": "expander", "id": "community_wisdom_" + wisdom, "title": "How families take it (%d)" % lines.size(), "blocks": lines}

# The expectations as they are lived: how far families keep to each, which the town's wisdom asks
# for. Read-only: the wisdom is what the community asks.
static func get_customs(city: City) -> Array:
	var social: TownSocial = city.social
	var blocks: Array = [{"kind": "heading", "text": "Customs forming"}]
	for norm_id: String in TownSocial.NORM_IDS:
		var norm: Dictionary = social.norms[norm_id]
		var asked_by: String = ""
		for wisdom: String in social.wisdoms:
			if GuidingWisdom.NORMS[wisdom] == norm_id:
				asked_by = GuidingWisdom.NAMES[wisdom]
		if asked_by == "" and int(norm["opportunities"]) == 0:
			continue
		var status: String = str(norm["status"])
		var tone: String = SP.TONE_GOOD if status != TownSocial.STATUS_NONE else SP.TONE_NEUTRAL
		var muted: Array = ["Kept to in about %d%% of families' choices so far." % roundi(float(norm["acceptance"]) * 100.0)]
		if asked_by != "":
			muted.append("The town's wisdom asks it: " + asked_by + ".")
		blocks.append({"kind": "card", "title": TownSocial.NORM_NAMES[norm_id], "tone": tone, "tag": status, "lines": ["Families " + str(TownSocial.NORM_PHRASES[norm_id]) + "."], "muted": muted})
	var open: int = social.disputes.filter(func(d: Dictionary) -> bool: return not bool(d["settled"])).size()
	if open > 0:
		blocks.append({"kind": "text", "text": "Unsettled disputes over land: %d%s" % [open, "; families are looking for agreed rules" if social.dispute_pressure >= 2 else ""], "tone": SP.TONE_CAUTION})
	return blocks

# Regard and leadership (TownRegard): who the town admires or resents, the most influential
# households and what each stands for, and from Village the Speaker of the Gathering, whom the Elder
# appoints from those three. Recognition is the families' own; the player only chooses the Speaker.
static func get_regard(city: City) -> Array:
	var social: TownSocial = city.social
	var village: bool = TownRegard.can_appoint(city)
	var blocks: Array = [{"kind": "heading", "text": "Regard and leadership", "note": "Speaker of the Gathering" if village else "a Speaker from Village"}]
	var speaker: Household = TownRegard.get_speaker(city)
	if speaker != null:
		var parts: Dictionary = TownRegard.get_influence(city, speaker)
		var lines: Array = [HouseholdCharacter.describe_convictions(speaker)]
		if social.speaker_policy_note != "":
			lines.append(social.speaker_policy_note)
		if social.speaker_stance != "":
			lines.append("On the community's priority it %s." % {CommunityPriority.SUPPORTS: "speaks for it", CommunityPriority.OPPOSES: "speaks against it"}.get(social.speaker_stance, "does not much mind"))
		var muted: Array = ["Families for it: %d. Against: %d." % [(parts["supporters"] as Array).size(), (parts["detractors"] as Array).size()], "Disputes it urged settled: %d of %d" % [int(social.speaker_record.get("mediated_settled", 0)), int(social.speaker_record.get("mediations", 0))], "It keeps its own counsel: the Elder appoints, but does not direct it."]
		blocks.append({"kind": "card", "title": "Speaker: " + city.get_household_label(speaker.id), "tag": "since day %d" % social.speaker_since, "lines": lines, "muted": muted})
	elif village:
		blocks.append({"kind": "card", "title": "Speaker of the Gathering", "tone": SP.TONE_CAUTION, "lines": ["The town is a Village: as Elder you may appoint one of its three most influential households to speak for the gathering."], "muted": ["The Speaker keeps its own counsel. It sways how families take the community's priority, decides who gets first claim on the stores within your rules, and urges settlement in disputes. Families judge it, and you, for the choice."]})
	var candidates: Array = TownRegard.get_ranked(city)
	for entry: Dictionary in candidates:
		var household: Household = entry["household"]
		var parts: Dictionary = entry["influence"]
		var lines: Array = [HouseholdCharacter.describe_convictions(household), TownRegard.describe_influence(parts)]
		var muted: Array = []
		var supporters: Array[String] = []
		for other: Household in (parts["supporters"] as Array).slice(0, 4):
			supporters.append(city.get_household_label(other.id))
		var detractors: Array[String] = []
		for other: Household in (parts["detractors"] as Array).slice(0, 4):
			detractors.append(city.get_household_label(other.id))
		muted.append("Backed by: " + (", ".join(supporters) if not supporters.is_empty() else "no one in particular"))
		muted.append("Opposed by: " + (", ".join(detractors) if not detractors.is_empty() else "no one in particular"))
		var leanings: Array[String] = []
		for priority: String in CommunityPriority.ALL:
			if CommunityPriority.get_view(city, household, priority)["stance"] == CommunityPriority.SUPPORTS:
				leanings.append(CommunityPriority.get_display_name(priority).to_lower())
		muted.append("Would back: " + (", ".join(leanings) if not leanings.is_empty() else "no priority strongly"))
		muted.append("As Speaker it would likely: " + str(TownRegard.POLICY_TEXT[TownRegard.choose_policy(city, household)["policy"]]))
		var card: Dictionary = {"kind": "card", "title": city.get_household_label(household.id), "tag": "influence %.1f" % float(parts["total"]), "lines": lines, "muted": muted}
		if household == speaker:
			card["tag"] = "Speaker"
		elif village:
			card["buttons"] = [{"text": "Appoint as Speaker" if speaker == null else "Make Speaker instead", "action": {"action": "appoint_speaker", "household": household.id}}]
		blocks.append(card)
	var recent: Array = []
	for entry: Dictionary in social.regard_log.slice(-5):
		var who: String = city.get_household_label(int(entry["household"]))
		recent.append({"kind": "text", "text": "%s's %s: admired by %d, resented by %d" % [who, TownSocial.RECOGNITION_NAMES[entry["kind"]], int(entry["admirers"]), int(entry["resenters"])], "muted": true})
	if not recent.is_empty():
		recent.reverse()
		blocks.append({"kind": "expander", "id": "community_regard", "title": "What families noticed lately", "blocks": recent})
	return blocks

static func get_gathering(city: City) -> Array:
	var social: TownSocial = city.social
	var voices: Array[String] = []
	for voice: Household in social.get_respected_voices():
		voices.append(city.get_household_label(voice.id))
	var trusting: int = 0
	var wary: int = 0
	for household: Household in city.households:
		trusting += 1 if household.trust >= 1 else 0
		wary += 1 if household.trust <= -1 else 0
	var lines: Array = ["Respected voices: " + (", ".join(voices) if not voices.is_empty() else "no family stands out yet")]
	var muted: Array = ["%d families trust how the gathering decides; %d are wary." % [trusting, wary]]
	var changes: int = social.get_recent_policy_changes()
	if changes > 0:
		muted.append("The community changed what it asks %d time%s in the last %d days." % [changes, "" if changes == 1 else "s", TownSocial.POLICY_WINDOW_DAYS])
	return [{"kind": "heading", "text": "The gathering"}, {"kind": "card", "title": "Informal gatherings of households", "lines": lines, "muted": muted}]
