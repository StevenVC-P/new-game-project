extends SceneTree

# A late town across a save: a quarter with its month part lived, kin and a voice in it, a sworn charter, a law, a
# great work underway, debts and a disputed estate. Saved and loaded, it plays on exactly as the town never saved.

const HousesTest = preload("res://tests/quarter_houses_validation.gd")
const MiddleYearsTest = preload("res://tests/middle_years_save_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	var town: City = make_town()
	check(town.quarters.has("month"), "the quarters' month is part lived")
	check(not (town.quarters.get("voices", {}) as Dictionary).is_empty(), "a quarter has a voice")
	check(not (town.quarters.get("kin", {}) as Dictionary).is_empty(), "and lines have kin there")
	check(TownCharter.is_sworn(town), "the charter is sworn")
	check(TownLaws.has_law(town, "equal_shares"), "a law is made")
	check(not GreatWorks.get_underway(town).is_empty(), "a great work is underway")
	check(not (town.hired.get("debts", []) as Array).is_empty(), "a family owes another")
	var saved: Dictionary = GameState.capture_city(town)
	var restored: City = GameState.restore_city(bytes_to_var(var_to_bytes(saved)))
	check(differ(town, restored) == "", "the save holds all of it: " + differ(town, restored))
	var parted: String = ""
	for day: int in Calendar.DAYS_PER_YEAR + 30:
		live_day(town, day)
		live_day(restored, day)
		parted = differ(town, restored) if day % 10 == 0 or day > Calendar.DAYS_PER_YEAR else ""
		if parted != "":
			parted = "day %d: %s" % [day + 1, parted]
			break
	check(parted == "", "and it plays on the same for a year. " + parted)
	print("late_town_save_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

func make_town() -> City:
	var town: City = HousesTest.make_city(400, 1.6)
	TownTenure.turn_on(town)
	HiredHands.turn_on(town)
	TownLaws.turn_on(town)
	TownCharter.turn_on(town)
	GreatWorks.turn_on(town)
	town.add_resource("food", 4000, "test")
	town.add_resource("wood", 2000, "test")
	for id: String in TownCharter.get_offers(town):
		TownCharter.add_aim(town, id)
	TownCharter.swear(town)
	town.laws["asked"] = {"why": TownLaws.LAWS["equal_shares"]["after"], "event": "a quarrel", "day": 0}
	TownLaws.make_law(town, "equal_shares")
	town.settlement.stage = SettlementStage.TOWN
	var quarter: Dictionary = TownQuarters.get_newest(town)
	QuarterHouses.add_kin(town, town.households[0].id, int(quarter["id"]), 12)
	for month: int in 200:
		if QuarterHouses.get_voice(town, quarter) == null:
			QuarterHouses.advance_month(town, month)
	for id: String in GreatWorks.get_choices(town):
		if GreatWorks.begin(town, id, int(quarter["id"])):
			break
	var lender: Household = town.households[1]
	var borrower: Household = town.households[2]
	TownLedger.set_share(lender, "food", 400)
	FamilyDebts.make(town, lender, borrower, 40)
	town.tenure["estates"] = [{"day": 0, "name": "the Smiths", "way": "whole", "first": lender.id, "heirs": [lender.id, borrower.id], "goods": {"tools": 4}, "worth": 40.0, "law": false}]
	for side: String in ["e", "s", "w"]:
		var other: Dictionary = TownQuarters.add(town, side)
		other["cohorts"] = quarter["cohorts"].duplicate(true)
		other["homes"] = quarter["homes"]
	# Into a month, and two days further, so it is saved with the quarters half through theirs.
	for day: int in Calendar.DAYS_PER_MONTH + 2:
		live_day(town, day)
	return town

func live_day(town: City, day: int) -> void:
	town.tick()
	if day % Calendar.DAYS_PER_MONTH == Calendar.DAYS_PER_MONTH - 1:
		town.advance_household_lifecycle_month()

func differ(one: City, two: City) -> String:
	return MiddleYearsTest.find_difference(GameState.capture_city(one), GameState.capture_city(two), "city")
