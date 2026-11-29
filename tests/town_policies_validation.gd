extends SceneTree

# Standing policies, POL1a (TownPolicies; owner, 2026-11-28: docs/sprint/briefs/POL1_standing_policies.md):
# the Hamlet rules unlock with the title; a rule answers only while its reading holds, through the
# player's own answer (no pause, no place in the governor's gap or caps, remembered as the player's),
# and passes the petition up otherwise, its card saying why; misfires bring the rule up at the next
# council, at most POLICY_REVIEWS_MAX at once; a town with policies on and no rule set plays exactly
# as one without them; a save made mid-season with rules, a log and newcomers waiting plays on as the
# original; and the Community page lists the rules, which the council card opens through main.gd.

const ConstructionTest = preload("res://tests/town_construction_validation.gd")
const MainScript = preload("res://scripts/main.gd")
const FOUNDING_SEED: int = 20261102
const SUMMER_COUNCIL_DAY: int = 3 * 30 + 1

var failure_count: int = 0

func _init() -> void:
	call_deferred("run_all")

func run_all() -> void:
	test_rules_unlock_at_hamlet()
	test_the_welcome_rule_answers_on_arrival()
	test_a_rule_answer_is_the_players_answer()
	test_a_rule_passes_up_what_it_cannot_decide()
	test_the_relief_rule()
	test_the_homes_rule()
	test_institutions_pause_a_rule()
	test_a_misfire_brings_the_rule_up()
	test_reviews_are_capped()
	test_no_rule_set_plays_as_without_policies(false)
	test_no_rule_set_plays_as_without_policies(true)
	test_a_save_mid_season_plays_on()
	test_switched_off_keeps_the_rules()
	test_a_save_from_before_policies_loads()
	test_a_saved_file_round_trip()
	test_a_passed_up_petition_survives_a_save()
	test_the_policies_section_lists_the_rules()
	root.size = Vector2i(1600, 900)
	await test_the_council_card_opens_the_rules()
	if failure_count > 0:
		push_error("Town policies validation failed: " + str(failure_count) + " failure(s)")
		quit(1)
		return
	print("Town policies validation passed.")
	quit()

func town(policies: bool = true, metas: Array = []) -> City:
	var city: City = ConstructionTest.make_city()
	city.influence.enabled = true
	city.social.set_enabled(true)
	city.set_meta("economy_no_proficiency_effects", true)
	if policies:
		city.set_meta("pol1a_policies", true)
	for meta: String in metas:
		city.set_meta(meta, true)
	city.resources["wood"] = 500
	city.resources["tools"] = 200
	TownCompact.set_preset(city, "shared")
	return city

# A town that is a Hamlet, with the given rules set at their starting days.
func hamlet(kinds: Array = [], metas: Array = []) -> City:
	var city: City = town(true, metas)
	city.settlement.stage = SettlementStage.HAMLET
	day(city, 2)
	for kind: String in kinds:
		TownPolicies.change(city, {"kind": kind, "change": "set"})
	return city

func day(city: City, today: int) -> void:
	city.construction.day = today
	TownPetitions.advance_day(city)

func kinds(city: City) -> Array:
	return city.petitions.map(func(r: Dictionary) -> String: return str(r["kind"]))

func arrive(city: City, household: Household, today: int) -> void:
	city.construction.day = today
	TownPetitions.on_arrival(city, household)

func relief_day(after: int) -> int:
	var today: int = after
	while today % 7 != TownPetitions.RELIEF_WEEKDAY or today % Calendar.DAYS_PER_MONTH == TownPetitions.MONTH_DAY:
		today += 1
	return today

func in_danger(household: Household) -> void:
	household.short_days_this_month = EconomyBalance.DANGER_SHORT_DAYS
	TownLedger.set_share(household, "food", 0)

func eating(city: City) -> float:
	return maxf(1.0, float(city.get_food_consumption_for_population(city.get_total_population())))

func test_rules_unlock_at_hamlet() -> void:
	var city: City = town()
	day(city, 2)
	_check(TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.LOCKED, "a camp has no rules yet")
	_check(not TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "set"}) and city.policies.is_empty(), "and none can be set")
	city.settlement.stage = SettlementStage.HAMLET
	day(city, 3)
	_check(int(city.policy_unlocked.get(TownPolicies.HAMLET, -1)) == 3, "the Hamlet rules unlock the day it is a hamlet: %s" % str(city.policy_unlocked))
	_check(TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "set"}) and TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.ACTIVE, "and a rule can be set")
	_check(TownPolicies.get_days(city, TownPetitions.NEWCOMER) == 30 and str(city.policies[TownPetitions.NEWCOMER]["otherwise"]) == TownPolicies.ASK, "starting at the wise player's 30 days, else asking: %s" % str(city.policies))
	city.settlement.stage = SettlementStage.CAMP
	day(city, 4)
	_check(TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.ACTIVE, "once earned, the rules stay unlocked")
	var off: City = town(false)
	off.settlement.stage = SettlementStage.HAMLET
	day(off, 3)
	_check(not TownPolicies.change(off, {"kind": TownPetitions.NEWCOMER, "change": "set"}), "without pol1a_policies there are no rules")

func test_the_welcome_rule_answers_on_arrival() -> void:
	var city: City = hamlet([TownPetitions.NEWCOMER])
	var guest: Household = city.households.back()
	var content: int = guest.contentment
	var opened: int = city.decisions_opened
	arrive(city, guest, 40)
	_check(city.petitions.is_empty() and city.newcomers_waiting.is_empty(), "the rule takes the newcomer in at once: %s, %s" % [str(kinds(city)), str(city.newcomers_waiting)])
	_check(city.decisions_opened == opened, "without a pause")
	_check(city.petition_last_day == -1, "and counting toward neither the gap nor the cap")
	_check(guest.contentment == mini(EconomyBalance.MAX_CONTENTMENT, content + 1), "welcomed, it is content")
	_check(int(city.petition_counts.get("newcomer:welcome:policy", 0)) == 1 and int(city.petition_counts.get("newcomer:welcome", 0)) == 0, "tallied as the rule's: %s" % str(city.petition_counts))
	_check(city.policy_log.size() == 1 and str(city.policy_log[0]["by"]) == TownPolicies.BY_RULE, "and logged: %s" % str(city.policy_log))
	var notices: Array[Dictionary] = TownPolicies.get_notices(city)
	_check(notices.size() == 1 and str(notices[0]["text"]).begins_with("The welcome rule took in ") and not bool(notices[0]["misfire"]), "one notice says so: %s" % str(notices))
	city.construction.day = 40 + EconomyBalance.POLICY_NOTICE_DAYS
	_check(TownPolicies.get_notices(city).is_empty(), "and passes after %d days" % EconomyBalance.POLICY_NOTICE_DAYS)

# A family can't tell a rule from a reply: the same effects either way.
func test_a_rule_answer_is_the_players_answer() -> void:
	var by_rule: City = hamlet([TownPetitions.RELIEF])
	var by_player: City = hamlet([], ["fl1_newcomers_on_arrival"])
	var today: int = relief_day(10)
	for city: City in [by_rule, by_player]:
		in_danger(city.households[0])
		day(city, today)
	_check(by_rule.petitions.is_empty(), "the rule gives")
	_check(kinds(by_player) == [TownPetitions.RELIEF], "the player is asked")
	if by_player.petitions.is_empty():
		return
	TownPetitions.answer(by_player, int(by_player.petitions[0]["id"]), TownPetitions.GIVE)
	var a: Household = by_rule.households[0]
	var b: Household = by_player.households[0]
	_check(a.trust == b.trust and TownLedger.get_share(a, "food") == TownLedger.get_share(b, "food") and a.grants_received == b.grants_received, "trust and food the same: %s / %s" % [str(a.trust), str(b.trust)])
	var memory_a: Dictionary = GameState.capture_city(by_rule)["households"][0]
	var memory_b: Dictionary = GameState.capture_city(by_player)["households"][0]
	_check(memory_a == memory_b, "and the family remembers it the same")

func test_a_rule_passes_up_what_it_cannot_decide() -> void:
	var city: City = hamlet([TownPetitions.NEWCOMER])
	var guest: Household = city.households.back()
	city.resources["food"] = int(eating(city) * 20.0)
	arrive(city, guest, 40)
	_check(city.newcomers_waiting.size() == 1, "with 20 days of food the rule passes the newcomer to the council: %s" % str(city.newcomers_waiting))
	day(city, SUMMER_COUNCIL_DAY)
	var record: Dictionary = {}
	for candidate: Dictionary in city.petitions:
		if str(candidate["kind"]) == TownPetitions.NEWCOMER:
			record = candidate
	_check(not record.is_empty() and str(record.get("policy_note", "")).begins_with("food would hold "), "it is brought, saying why: %s" % str(record))
	_check(int(city.petition_counts.get("newcomer:passed:policy", 0)) == 1, "tallied as passed up: %s" % str(city.petition_counts))
	var card: Dictionary = {}
	for candidate: Dictionary in TownPetitions.get_cards(city):
		if str(candidate["title"]).ends_with("asks to stay"):
			card = candidate
	_check(not card.is_empty() and (card["lines"] as Array).any(func(l: String) -> bool: return l.begins_with("Your welcome rule didn't decide it: food would hold ") and l.contains("your rule asks for 30")), "the card says why the rule didn't decide it: %s" % str(card.get("lines", [])))
	_check(not card.is_empty() and (card["buttons"] as Array).any(func(b: Dictionary) -> bool: return str(b["action"]["action"]) == "show_policies" and str(b["action"]["kind"]) == TownPetitions.NEWCOMER), "with a link to the rule")
	_check(TownPolicies.get_tally(city, TownPetitions.NEWCOMER)["passed"] == 1, "and the rule's tally counts it")

func test_the_relief_rule() -> void:
	var city: City = hamlet([TownPetitions.RELIEF])
	var family: Household = city.households[0]
	in_danger(family)
	var today: int = relief_day(10)
	# The governor would hold a petition back today; a rule's answer doesn't wait for it.
	city.petition_last_day = today - 1
	day(city, today)
	_check(city.petitions.is_empty() and TownLedger.get_share(family, "food") > 0, "the rule gives while the community would keep 30 days: share %d" % TownLedger.get_share(family, "food"))
	_check(int(city.petition_counts.get("relief:give:policy", 0)) == 1 and city.petition_last_day == today - 1, "without touching the pace: %s" % str(city.petition_counts))
	var short: City = hamlet([TownPetitions.RELIEF])
	var hungry: Household = short.households[0]
	in_danger(hungry)
	var amount: int = TownPetitions.get_relief_amount(short, hungry)
	short.resources["food"] = amount + int(eating(short) * 10.0)
	day(short, today)
	_check(kinds(short) == [TownPetitions.RELIEF] and str(short.petitions[0].get("policy_note", "")).begins_with("after giving, the community would keep 10 days"), "keeping only 10 days, it passes up: %s" % str(short.petitions))
	var blocked: City = hamlet([TownPetitions.RELIEF])
	in_danger(blocked.households[0])
	blocked.resources["food"] = amount + int(eating(blocked) * 10.0)
	blocked.petition_last_day = today - 1
	day(blocked, today)
	_check(blocked.petitions.is_empty() and blocked.policy_log.is_empty(), "passed up while the pace holds petitions back, nothing opens and nothing is logged")

func test_the_homes_rule() -> void:
	var city: City = hamlet([TownPetitions.SETTLER])
	var homes: int = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.is_home()).size()
	day(city, 40)
	TownPetitions.on_settler_blocked(city)
	var built: int = city.construction.projects.filter(func(p: ConstructionProject) -> bool: return p.is_home()).size()
	_check(int(city.petition_counts.get("settler:build_home:policy", 0)) == 1, "the homes rule builds now: %s" % str(city.petition_counts))
	_check(built == homes + 1 or int(city.petition_counts.get("settler:no_room", 0)) == 1, "a home for settlers is planned: %d -> %d" % [homes, built])
	_check(not city.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY), "and nothing waits for the council")
	var short: City = hamlet([TownPetitions.SETTLER])
	short.resources["wood"] = 0
	day(short, 40)
	TownPetitions.on_settler_blocked(short)
	_check(short.petition_recent.has(TownPetitions.SETTLER_BLOCKED_KEY) and int(short.petition_counts.get("settler:build_home:policy", 0)) == 0, "without the timber, the settler waits for the council as before")
	day(short, SUMMER_COUNCIL_DAY)
	var record: Dictionary = {}
	for candidate: Dictionary in short.petitions:
		if str(candidate["kind"]) == TownPetitions.SETTLER:
			record = candidate
	_check(str(record.get("policy_note", "")).contains("timber"), "and is brought, saying why: %s" % str(record))

func test_institutions_pause_a_rule() -> void:
	var city: City = hamlet([TownPetitions.RELIEF])
	city.compact = {}
	_check(TownPolicies.get_state(city, TownPetitions.RELIEF) == TownPolicies.PAUSED and TownPolicies.get_missing_institution(city, TownPetitions.RELIEF) == "a compact", "relief pauses without a compact")
	var lonely: City = hamlet([TownPetitions.NEWCOMER])
	lonely.social.set_enabled(false)
	_check(TownPolicies.get_state(lonely, TownPetitions.NEWCOMER) == TownPolicies.PAUSED and TownPolicies.get_missing_institution(lonely, TownPetitions.NEWCOMER) == "the gathering", "a rule pauses without the gathering")
	arrive(lonely, lonely.households.back(), 40)
	_check(lonely.newcomers_waiting.size() == 1 and not lonely.newcomers_waiting[0].has("policy_note"), "and its petitions come to the player")

func test_a_misfire_brings_the_rule_up() -> void:
	var city: City = hamlet([TownPetitions.NEWCOMER])
	arrive(city, city.households.back(), 40)
	city.resources["food"] = int(eating(city) * 10.0)
	day(city, 42)
	var rule: Dictionary = city.policies[TownPetitions.NEWCOMER]
	_check(str(city.policy_log[0]["misfire"]).begins_with("food fell to 10 days"), "food falling below the rule's days after a welcome is a misfire: %s" % str(city.policy_log[0]))
	_check(str(rule["review"]) != "" and not bool(rule["reviewing"]), "the rule is flagged for the next council: %s" % str(rule))
	_check(TownPolicies.get_days(city, TownPetitions.NEWCOMER) == 30, "and nothing adjusts itself")
	var notices: Array[Dictionary] = TownPolicies.get_notices(city)
	_check(not notices.is_empty() and bool(notices[0]["misfire"]), "a misfire notice: %s" % str(notices))
	var overview: Array = SidebarOverviewPage.build({"city": city})
	_check(overview.any(func(b: Dictionary) -> bool: return (b.get("buttons", []) as Array).any(func(x: Dictionary) -> bool: return str(x["action"].get("action", "")) == "show_policies" and str(x["action"].get("kind", "")) == TownPetitions.NEWCOMER)), "on the Overview, with Open this rule")
	_check(not SidebarOverviewPage.get_attention(city).any(func(c: Dictionary) -> bool: return str(c["title"]).begins_with("The welcome rule")), "apart from Needs attention: a notice is not a decision")
	var opened: int = city.decisions_opened
	day(city, SUMMER_COUNCIL_DAY)
	_check(bool(rule["reviewing"]), "at the council it comes up for review")
	_check(city.decisions_opened == opened + 1 + city.petitions.size(), "the review is part of the council's one pause")
	var council: Dictionary = TownPetitions.get_cards(city)[0]
	_check((council["lines"] as Array).any(func(l: String) -> bool: return l == "Policies: 1 active, 1 to review."), "the council card says so: %s" % str(council["lines"]))
	_check((council["buttons"] as Array).any(func(b: Dictionary) -> bool: return str(b["text"]) == "Review policies" and bool(b["action"].get("review", false))), "with Review policies")
	_check(TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "step", "steps": 1}) and TownPolicies.get_days(city, TownPetitions.NEWCOMER) == 45, "changing it a step")
	_check(str(rule["review"]) == "" and not bool(rule["reviewing"]), "settles the review")
	_check(not (TownPetitions.get_cards(city)[0]["buttons"] as Array).any(func(b: Dictionary) -> bool: return str(b["text"]) == "Review policies"), "and the button goes")
	var gone: City = hamlet([TownPetitions.RELIEF])
	var family: Household = gone.households[0]
	in_danger(family)
	day(gone, relief_day(10))
	gone.households.erase(family)
	day(gone, 42)
	_check(str(gone.policy_log[0]["misfire"]).contains("left anyway"), "relief given to a family that leaves anyway is a misfire: %s" % str(gone.policy_log[0]))
	var fine: City = hamlet([TownPetitions.NEWCOMER])
	arrive(fine, fine.households.back(), 40)
	for today: int in [42, 72, 102]:
		day(fine, today)
	_check(bool(fine.policy_log[0]["checked"]) and str(fine.policy_log[0]["misfire"]) == "" and str(fine.policies[TownPetitions.NEWCOMER]["review"]) == "", "an answer that holds up for %d days is settled" % EconomyBalance.POLICY_REVIEW_DAYS)

func test_reviews_are_capped() -> void:
	var city: City = hamlet(TownPolicies.KINDS[TownPolicies.HAMLET])
	for kind: String in TownPolicies.KINDS[TownPolicies.HAMLET]:
		city.policies[kind]["review"] = "a test misfire"
	day(city, SUMMER_COUNCIL_DAY)
	_check(TownPolicies.get_reviewing(city).size() == EconomyBalance.POLICY_REVIEWS_MAX, "at most %d come up a council: %s" % [EconomyBalance.POLICY_REVIEWS_MAX, str(TownPolicies.get_reviewing(city))])
	TownPolicies.change(city, {"kind": TownPolicies.get_reviewing(city)[0], "change": "keep"})
	day(city, 2 * SUMMER_COUNCIL_DAY - 1)
	_check(TownPolicies.get_reviewing(city).size() == EconomyBalance.POLICY_REVIEWS_MAX, "the third comes up at the next")
	TownPolicies.change(city, {"kind": TownPetitions.RELIEF, "change": "suspend"})
	_check(TownPolicies.get_state(city, TownPetitions.RELIEF) == TownPolicies.SUSPENDED and str(city.policies[TownPetitions.RELIEF]["review"]) == "", "suspending settles one too")

# Field for field, a town with policies on and no rule set is the town without them (FL3 alone),
# the switch itself aside; also when both are hamlets with the rules unlocked from the first day.
func test_no_rule_set_plays_as_without_policies(unlocked: bool) -> void:
	var with: City = town(true)
	var without: City = town(false)
	for city: City in [with, without]:
		city.resources["food"] = 400
		in_danger(city.households[0])
		if unlocked:
			city.settlement.stage = SettlementStage.HAMLET
	for today in range(1, 241):
		for city: City in [with, without]:
			city.tick()
			if today == 50:
				TownPetitions.on_arrival(city, city.households[1])
			if today % Calendar.DAYS_PER_MONTH == 0:
				city.advance_household_lifecycle_month()
	_check(with.policy_unlocked == without.policy_unlocked and (not unlocked or with.policy_unlocked.has(TownPolicies.HAMLET)), "both note the same unlocks: %s" % str(with.policy_unlocked))
	_check(with.policies_enabled and not without.policies_enabled, "the switch is noted in the town that has it")
	var a: Dictionary = GameState.capture_city(with)
	(a["fields"] as Dictionary).erase("policies_enabled")
	var b: Dictionary = GameState.capture_city(without)
	(b["fields"] as Dictionary).erase("policies_enabled")
	_check(a == b, "and play exactly the same (unlocked: %s)" % str(unlocked))

func test_a_save_mid_season_plays_on() -> void:
	var original: City = hamlet([TownPetitions.NEWCOMER, TownPetitions.RELIEF])
	for today in range(3, 41):
		original.tick()
	arrive(original, original.households.back(), original.construction.day)
	TownPolicies.change(original, {"kind": TownPetitions.NEWCOMER, "change": "suspend"})
	arrive(original, original.households[4], original.construction.day)
	_check(original.policy_log.size() == 1 and original.newcomers_waiting.size() == 1, "saved with a log and a newcomer waiting: %s, %s" % [str(original.policy_log), str(original.newcomers_waiting)])
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	# Comparison metas are not saved; the test's own is set again. Policies stay on through the town's
	# own saved switch.
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.policies_enabled and TownPolicies.is_on(loaded), "policies come back on with the save")
	_check(loaded.policies == original.policies and loaded.policy_log == original.policy_log and loaded.newcomers_waiting == original.newcomers_waiting and loaded.policy_unlocked == original.policy_unlocked, "the rules, the log and the waiting come back")
	for city: City in [original, loaded]:
		TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "resume"})
		for today in range(1, 151):
			city.tick()
			if today % Calendar.DAYS_PER_MONTH == 0:
				city.advance_household_lifecycle_month()
	_check(GameState.capture_city(loaded) == GameState.capture_city(original), "and the loaded town plays on exactly as the original")

# The town's switch, off mid-game: no rule answers, and the rules and log are kept for when it is on.
func test_switched_off_keeps_the_rules() -> void:
	var city: City = town(false)
	city.policies_enabled = true
	city.settlement.stage = SettlementStage.HAMLET
	day(city, 2)
	TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "set"})
	arrive(city, city.households.back(), 40)
	_check(city.policy_log.size() == 1, "on, the rule answers")
	city.policies_enabled = false
	arrive(city, city.households[4], 41)
	_check(city.newcomers_waiting.size() == 1 and not city.newcomers_waiting[0].has("policy_note"), "off, the newcomer waits for the council as in FL3")
	_check(city.policies.has(TownPetitions.NEWCOMER) and city.policy_log.size() == 1, "and the rule and its log are kept")
	city.policies_enabled = true
	_check(TownPolicies.get_state(city, TownPetitions.NEWCOMER) == TownPolicies.ACTIVE, "on again, it stands as it was")

# A save from before POL1a: the six fields missing. It loads with policies off and FL3 on, decides as
# FL3 does, and notes its founders and its unlock on the first day.
func test_a_save_from_before_policies_loads() -> void:
	var original: City = town(false)
	original.settlement.stage = SettlementStage.HAMLET
	for today in range(1, 31):
		original.tick()
	var data: Dictionary = GameState.capture_city(original)
	for key: String in ["newcomers_waiting", "policies", "policy_unlocked", "policy_log", "founders_values", "policies_enabled"]:
		_check((data["fields"] as Dictionary).erase(key), "the save holds %s" % key)
	var loaded: City = GameState.restore_city(data)
	_check(loaded != null and not loaded.policies_enabled and loaded.policies.is_empty() and loaded.policy_log.is_empty() and loaded.newcomers_waiting.is_empty(), "it loads, policies off")
	if loaded == null:
		return
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.founders_values.is_empty() and loaded.policy_unlocked.is_empty(), "with nothing noted yet")
	loaded.tick()
	_check(not loaded.founders_values.is_empty() and loaded.policy_unlocked.has(TownPolicies.HAMLET), "the first day notes its founders and its unlock: %s" % str(loaded.policy_unlocked))
	arrive(loaded, loaded.households.back(), loaded.construction.day)
	_check(loaded.newcomers_waiting.size() == 1 and loaded.petitions.is_empty(), "and a newcomer waits for the council, as FL3 decides")
	_check(not TownPolicies.change(loaded, {"kind": TownPetitions.NEWCOMER, "change": "set"}), "no rule can be set while policies are off")

# Through a save file (SaveStore), as the game writes and reads one.
func test_a_saved_file_round_trip() -> void:
	var directory: String = "user://town_policies_validation_%d" % OS.get_process_id()
	var original: City = hamlet([TownPetitions.NEWCOMER, TownPetitions.SETTLER])
	arrive(original, original.households.back(), 40)
	TownPolicies.change(original, {"kind": TownPetitions.SETTLER, "change": "suspend"})
	original.policies[TownPetitions.NEWCOMER]["review"] = "a test misfire"
	var store: SaveStore = SaveStore.new(directory)
	_check(store.write("Policies", {"format": GameState.FORMAT, "name": "Policies", "saved_unix": 1}, {"city": GameState.capture_city(original)}) == OK, "the save is written")
	var state: Dictionary = store.read_state(store.slot_path("Policies"))
	var loaded: City = GameState.restore_city(state["city"]) if state.has("city") else null
	_check(loaded != null and GameState.capture_city(loaded) == GameState.capture_city(original), "and read back field for field")
	store.delete(store.slot_path("Policies"))
	DirAccess.remove_absolute(directory)

func test_a_passed_up_petition_survives_a_save() -> void:
	var original: City = hamlet([TownPetitions.NEWCOMER])
	original.resources["food"] = int(eating(original) * 20.0)
	arrive(original, original.households.back(), 40)
	day(original, SUMMER_COUNCIL_DAY)
	_check(original.petitions.any(func(r: Dictionary) -> bool: return r.has("policy_note")), "a petition the rule passed up stands open")
	var loaded: City = GameState.restore_city(GameState.capture_city(original))
	loaded.set_meta("economy_no_proficiency_effects", true)
	_check(loaded.petitions == original.petitions, "it comes back with its reason")
	_check(TownPetitions.get_cards(loaded) == TownPetitions.get_cards(original), "and its card, the rule's reason and link included")

func test_the_policies_section_lists_the_rules() -> void:
	var city: City = hamlet([TownPetitions.NEWCOMER, TownPetitions.RELIEF])
	TownPolicies.change(city, {"kind": TownPetitions.RELIEF, "change": "suspend"})
	var section: Dictionary = find_block(SidebarCommunityPage.build({"city": city}), SidebarCommunityPage.POLICIES_ID)
	_check(not section.is_empty() and str(section["title"]) == "Policies (1 active)", "the Community page has one Policies line: %s" % str(section.get("title", "")))
	if section.is_empty():
		return
	var tags: Dictionary = {}
	for block: Dictionary in section["blocks"]:
		if str(block.get("kind", "")) == "card":
			tags[str(block["title"])] = str(block.get("tag", ""))
	_check(tags.get("Newcomers") == "active" and tags.get("Relief") == "suspended" and tags.get("Homes for settlers") == "not set", "each Hamlet rule with its state: %s" % str(tags))
	_check(tags.get("Village by-laws") == "locked" and tags.get("Town offices") == "locked", "and the tiers ahead, locked: %s" % str(tags))
	var detail: Dictionary = find_block(section["blocks"], SidebarCommunityPage.POLICY_DETAIL_PREFIX + TownPetitions.NEWCOMER)
	_check(not detail.is_empty() and find_action(detail["blocks"], func(a: Dictionary) -> bool: return str(a.get("action", "")) == "policy" and str(a.get("change", "")) == "step"), "a rule's detail offers its steppers")
	var off: City = town(false)
	var off_section: Dictionary = find_block(SidebarCommunityPage.build({"city": off}), SidebarCommunityPage.POLICIES_ID)
	_check(str(off_section.get("title", "")) == "Policies (off)" and (off_section["blocks"] as Array).size() == 1 and find_action(off_section["blocks"], func(a: Dictionary) -> bool: return str(a.get("action", "")) == "set_policies" and bool(a.get("on", false))), "policies off (the default), the section holds only the switch: %s" % str(off_section))

func find_block(blocks: Array, id: String) -> Dictionary:
	for block: Dictionary in blocks:
		if str(block.get("kind", "")) == "expander":
			if str(block["id"]) == id:
				return block
			var inner: Dictionary = find_block(block["blocks"], id)
			if not inner.is_empty():
				return inner
	return {}

func find_action(blocks: Array, matches: Callable) -> bool:
	for block: Dictionary in blocks:
		for button: Dictionary in block.get("buttons", []):
			if matches.call(button["action"]):
				return true
	return false

# In the real game: the council card's Review policies, clicked on the Overview, opens the Community
# page at the rule up for review; the click is the sidebar's only (the page newly shown doesn't take
# it too); and a stepper clicked there changes the rule through main.gd's actions.
func test_the_council_card_opens_the_rules() -> void:
	var main: Node2D = MainScript.new()
	main.families_lead_by_default = true
	main.use_authored_world = true
	root.add_child(main)
	main.rng.seed = FOUNDING_SEED
	var region: WorldMapData.Region = main.world_map_data.find_region_by_name("Meander Plains")
	main.world_map_view.request_region_entry(region.id)
	main.wait_for_neighbourhood_job()
	await _settle()
	main.set_pending_founding_tile(main.region_founding_sites[0])
	_check(main.found_player_city_at_pending_site(), "founding should open the town")
	await _settle()
	main.simulation_clock.pause()
	var city: City = main.cities[main.selected_city_index]
	city.set_meta("pol1a_policies", true)
	city.policy_unlocked[TownPolicies.HAMLET] = city.construction.day
	TownPolicies.change(city, {"kind": TownPetitions.NEWCOMER, "change": "set"})
	city.policies[TownPetitions.NEWCOMER]["review"] = "a test misfire"
	city.council_season = city.get_season_index()
	city.council_day = city.construction.day
	TownPolicies.on_council(city)
	main.show_sidebar_tab(TownSidebar.TAB_OVERVIEW)
	var before: Dictionary = city.policies.duplicate(true)
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "show_policies" and bool(a.get("review", false))), "the council card offers Review policies")
	var sidebar: TownSidebar = main.town_sidebar
	_check(sidebar.tab == TownSidebar.TAB_COMMUNITY, "clicking it opens the Community page: %s" % sidebar.tab)
	_check(bool(sidebar.expanded.get(SidebarCommunityPage.POLICIES_ID, false)) and bool(sidebar.expanded.get(SidebarCommunityPage.POLICY_DETAIL_PREFIX + TownPetitions.NEWCOMER, false)), "at Policies, the rule to review open: %s" % str(sidebar.expanded))
	_check(city.policies == before, "and the click went no further than the switch")
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "policy" and a.get("change") == "step" and int(a.get("steps", 0)) == 1), "the rule's detail offers More days")
	_check(TownPolicies.get_days(city, TownPetitions.NEWCOMER) == 45 and str(city.policies[TownPetitions.NEWCOMER]["review"]) == "", "and clicking it changes the rule a step, settling its review: %s" % str(city.policies))
	# The player's own switch: off by default in a town without the comparison meta, and clicked on and
	# off again through main.gd, it sets the saved choice and keeps the rules.
	city.remove_meta("pol1a_policies")
	city.policies_enabled = false
	_check(not TownPolicies.is_on(city), "without the meta, policies are off")
	main.show_sidebar_tab(TownSidebar.TAB_COMMUNITY)
	sidebar.expanded[SidebarCommunityPage.POLICIES_ID] = true
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "set_policies" and bool(a.get("on", false))), "the Policies section offers On")
	_check(city.policies_enabled and TownPolicies.is_on(city) and city.policies.has(TownPetitions.NEWCOMER), "clicking it turns standing policies on, the rule kept")
	_check(await _click_action(main, func(a: Dictionary) -> bool: return a.get("action") == "set_policies" and not bool(a.get("on", true))), "and offers Off")
	_check(not city.policies_enabled and not TownPolicies.is_on(city) and city.policies.has(TownPetitions.NEWCOMER), "which turns them off again")
	main.regional_terrain.wait_for_tasks()
	main.queue_free()
	await _settle()

func _click_action(main: Node2D, matches: Callable) -> bool:
	var sidebar: TownSidebar = main.town_sidebar
	sidebar.rebuild()
	for prim: Dictionary in sidebar.prims:
		if str(prim["p"]) != "hit" or not matches.call(prim["action"]):
			continue
		var rect: Rect2 = prim["rect"]
		sidebar.scroll_to(rect.position.y - TownSidebar.HEADER_HEIGHT - 20.0)
		_click(sidebar.position + rect.get_center() - Vector2(0.0, sidebar.get_scroll()))
		await _settle()
		return true
	return false

func _click(position: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		event.global_position = position
		root.push_input(event)

func _settle() -> void:
	for _frame in range(3):
		await process_frame

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error(message)
