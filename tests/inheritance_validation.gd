extends SceneTree

# What a family leaves (Inheritance): it goes whole or shared by what the family believed, nothing made up or lost;
# a workshop goes with it; those passed over mind; the player's judgement moves the goods; the town may make a law of
# it, which then holds for all; and with no child here it is the town's.

const TenureTest = preload("res://tests/town_tenure_validation.gd")

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	check_whole()
	check_shared()
	check_turning()
	check_no_heir()
	check_laws()
	print("inheritance_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

# The first family is old and has three children's homes: the second, third and fourth.
func make_town() -> City:
	var town: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	town.social.set_enabled(true)
	TownCompact.set_preset(town, "shared")
	TownTenure.turn_on(town)
	TownLaws.turn_on(town)
	for household: Household in town.households:
		household.value_strengths = {}
		household.values = {}
		household.stores_share = {}
		household.larder = 0.0
	var old: Household = town.households[0]
	for index: int in [1, 2, 3]:
		town.households[index].parent_household_id = old.id
	town.add_resource("food", 200, "test")
	TownLedger.set_share(old, "food", 200)
	town.add_resource("tools", 10, "test")
	TownLedger.set_share(old, "tools", 10)
	old.larder = 30.0
	return town

func hold(household: Household, value: String) -> void:
	HouseholdCharacter.set_strength(household, value, 2)

func count(town: City, good: String) -> int:
	return town.households.reduce(func(sum: int, h: Household) -> int: return sum + TownLedger.get_share(h, good), 0)

func share(town: City, good: String) -> Array:
	return [1, 2, 3].map(func(id: int) -> int: return TownLedger.get_share(town.get_household_by_id(town.get_meta("ids")[id]), good))

func end_old(town: City) -> void:
	town.set_meta("ids", town.households.map(func(h: Household) -> int: return h.id))
	town.complete_old_couple_lifecycle(town.households[0])

func check_whole() -> void:
	var town: City = make_town()
	hold(town.households[0], "fathers_line")
	var shop: Building = Building.new(-1, BuildingTiers.get_upgrade_type(BuildingTiers.get_hand_work_type(Building.BUILDING_TOOLMAKER)), Vector2i(10, 10))
	town.add_building(shop)
	town.tenure["holds"][shop.id] = {"owners": [town.households[0].id], "carry": 0.0, "turn": 0}
	var eldest: Household = town.households[1]
	var next: Household = town.households[2]
	hold(town.households[3], "fathers_line")
	var last: Household = town.households[3]
	end_old(town)
	check(share(town, "food") == [200, 0, 0] and share(town, "tools") == [10, 0, 0] and is_equal_approx(eldest.larder, 30.0), "a father's line leaves all of it to the eldest")
	check(TownTenure.get_owners(town, shop) == [eldest.id], "with the workshop")
	check(HouseholdMemory.get_disposition(next, eldest.id) == -1 and HouseholdMemory.get_disposition(last, eldest.id) == 0, "one passed over minds, and one who holds with it doesn't")
	check(Inheritance.get_cards(town).size() == 1 and Inheritance.get_quarrels(town).size() == 1, "and it comes to the player: %s" % [Inheritance.get_cards(town)[0]["lines"]])
	town.construction.day += EconomyBalance.ESTATE_WAIT_DAYS
	TownTenure.advance_month(town)
	check(Inheritance.get_quarrels(town).is_empty() and share(town, "food") == [200, 0, 0], "unanswered, it stands")

func check_shared() -> void:
	var town: City = make_town()
	hold(town.households[0], "egalitarian")
	end_old(town)
	check(count(town, "food") == 200 and count(town, "tools") == 10 and share(town, "tools") == [4, 3, 3], "shared out, every child has a part and nothing is lost: %s %s" % [share(town, "food"), share(town, "tools")])
	check(Inheritance.get_cards(town).is_empty(), "and nobody quarrels")
	var proud: City = make_town()
	hold(proud.households[1], "strongest_line")
	end_old(proud)
	check(Inheritance.get_cards(proud).size() == 1, "unless the eldest thinks it should be whole")

func check_turning() -> void:
	var town: City = make_town()
	hold(town.households[0], "mothers_line")
	var eldest: Household = town.households[1]
	var next: Household = town.households[2]
	end_old(town)
	var before: Array = [eldest.trust, next.trust]
	TownTenure.act(town, Inheritance.get_cards(town)[0]["buttons"][0]["action"])
	check(count(town, "food") == 200 and share(town, "food") == [68, 66, 66] and is_equal_approx(eldest.larder, 10.0), "judged for the others, it is shared out: %s" % [share(town, "food")])
	check(eldest.trust == before[0] - 1 and next.trust == before[1] + 1 and HouseholdMemory.get_disposition(next, eldest.id) == 0, "one resents it, the others are glad, and the quarrel mends")
	check(Inheritance.get_quarrels(town).is_empty(), "and it is settled")
	var proud: City = make_town()
	hold(proud.households[1], "strongest_line")
	end_old(proud)
	TownTenure.act(proud, Inheritance.get_cards(proud)[0]["buttons"][0]["action"])
	check(share(proud, "food") == [200, 0, 0], "or gathered back to one: %s" % [share(proud, "food")])

func check_no_heir() -> void:
	var town: City = make_town()
	for household: Household in town.households:
		household.parent_household_id = -1
	var food: int = int(town.resources["food"])
	var common: int = TownLedger.get_community(town, "food")
	end_old(town)
	check(int(town.resources["food"]) == food + 30 and TownLedger.get_community(town, "food") == common + 230, "with no child here it is the town's")

func check_laws() -> void:
	var town: City = make_town()
	hold(town.households[0], "mothers_line")
	town.settlement.stage = SettlementStage.VILLAGE
	end_old(town)
	TownTenure.act(town, Inheritance.get_cards(town)[0]["buttons"][1]["action"])
	check(str((town.laws["asked"] as Dictionary).get("why", "")) == "estate" and TownLaws.get_proposals(town, "estate").size() == 2, "a quarrel makes the town ask for a law")
	var ruled: City = make_town()
	hold(ruled.households[0], "mothers_line")
	ruled.laws["book"] = [{"id": "equal_shares", "day": 0, "after": "", "keeper": ruled.households[4].id}]
	end_old(ruled)
	check(share(ruled, "food") == [68, 66, 66], "and with one, it holds whatever the family believed: %s" % [share(ruled, "food")])
	check(TownLaws.get_factor(ruled, "riches") < 1.0, "no fortune grows as large under it")
