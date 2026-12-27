extends SceneTree

# What families owe one another (FamilyDebts): the hungry with work of their own borrow, on terms the lender's beliefs
# set; they pay out of what they can spare; late, they are forgiven, given time or lose the workshop; the player may
# let it go, pay or forbid; laws hold; and a debt outlives a lender but not its borrower's estate.

var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		push_error("FAILED: " + what)
	failures += 0 if passed else 1

func run() -> void:
	check_lending()
	check_paying()
	check_late()
	check_the_player()
	check_laws()
	check_ends()
	print("family_debts_validation: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)

# The first family is hungry and has a workshop of its own; the second has food for a year.
func make_town(borrows: bool = true) -> City:
	var town: City = City.new("Test", Vector2(3, 4), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, 7)
	town.social.set_enabled(true)
	TownCompact.set_preset(town, "shared")
	TownTenure.turn_on(town)
	TownLaws.turn_on(town)
	HiredHands.turn_on(town)
	for household: Household in town.households:
		household.value_strengths = {}
		household.values = {}
		household.stores_share = {}
		household.larder = 0.0
		household.ties = []
	var poor: Household = town.households[0]
	var rich: Household = town.households[1]
	var shop: Building = Building.new(-1, BuildingTiers.get_upgrade_type(BuildingTiers.get_hand_work_type(Building.BUILDING_TOOLMAKER)), Vector2i(10, 10))
	town.add_building(shop)
	shop.assigned_household_id = poor.id
	town.tenure["holds"][shop.id] = {"owners": [poor.id], "carry": 0.0, "turn": 0}
	town.add_resource("food", 1000, "test")
	TownLedger.set_share(rich, "food", 1000)
	poor.short_today = borrows
	poor.short_days_this_month = 5
	hold(rich, "charitable", 1)
	return town

func hold(household: Household, value: String, strength: int = 2) -> void:
	HouseholdCharacter.set_strength(household, value, strength)

func food(town: City, index: int) -> int:
	return TownLedger.get_share(town.households[index], "food")

func total(town: City) -> int:
	return town.households.reduce(func(sum: int, h: Household) -> int: return sum + TownLedger.get_share(h, "food"), 0)

# A debt a year old, with the lender this sort of family.
func late(value: String) -> City:
	var town: City = make_town()
	FamilyDebts.lend(town)
	town.households[1].value_strengths = {}
	town.households[1].values = {}
	hold(town.households[1], value)
	town.households[0].short_today = false
	TownLedger.set_share(town.households[0], "food", 0)
	town.construction.day += Calendar.DAYS_PER_YEAR
	FamilyDebts.get_debts(town)[0]["owed"] = float(TownTenure.get_price(town.buildings[-1]))
	FamilyDebts.advance_month(town)
	return town

func check_lending() -> void:
	var town: City = make_town()
	HiredHands.plan_day(town)
	var debts: Array = FamilyDebts.get_debts(town)
	check(debts.size() == 1 and HiredHands.count(town) == 0, "a hungry family with its own work borrows before it works for another")
	check(food(town, 0) > 0 and total(town) == 1000, "the food is the lender's own")
	var kind: float = float(debts[0]["owed"]) / food(town, 0)
	hold(town.households[1], "acquisitive", 2)
	town.households[1].value_strengths.erase("charitable")
	check(kind < 1.1 and FamilyDebts.get_rate(town.households[1], town.households[0]) > 0.3, "the charitable ask little more than they gave, the grasping much more (%.2f, %.2f)" % [kind, 1.0 + FamilyDebts.get_rate(town.households[1], town.households[0])])
	HiredHands.plan_day(town)
	check(debts.size() == 1, "no one lends to a family that still owes")
	var cold: City = make_town()
	cold.households[1].value_strengths = {}
	hold(cold.households[1], "each_to_their_own")
	FamilyDebts.lend(cold)
	check(FamilyDebts.get_debts(cold).is_empty(), "and some never lend")
	check(FamilyDebts.describe(town, town.households[0]).begins_with("Owes") and FamilyDebts.describe(town, town.households[1]).begins_with("Is owed"), "both cards say so")

func check_paying() -> void:
	var town: City = make_town()
	FamilyDebts.lend(town)
	TownLedger.set_share(town.households[0], "food", 0)
	FamilyDebts.advance_month(town)
	check(FamilyDebts.get_owed_by(town, town.households[0].id) > 0.0 and food(town, 0) == 0, "it doesn't pay with what it needs")
	town.add_resource("food", 2000, "test")
	TownLedger.set_share(town.households[0], "food", 2000)
	var all: int = total(town)
	FamilyDebts.advance_month(town)
	check(FamilyDebts.get_debts(town).is_empty() and total(town) == all, "with plenty it pays, and nothing is lost")
	check(HouseholdMemory.get_disposition(town.households[1], town.households[0].id) == 1, "and is thought the better of")

func check_late() -> void:
	check(FamilyDebts.get_debts(late("charitable")).is_empty(), "a year late, the charitable forgive it")
	var town: City = late("acquisitive")
	check(FamilyDebts.get_claims(town).size() == 1 and FamilyDebts.get_cards(town).size() == 1, "others claim the workshop, and the player is asked: %s" % [FamilyDebts.get_cards(town)[0]["title"]])
	town.construction.day += EconomyBalance.DEBT_CLAIM_DAYS
	FamilyDebts.advance_month(town)
	check(TownTenure.get_owners(town, town.buildings[-1]) == [town.households[1].id] and town.buildings[-1].assigned_household_id == town.households[0].id, "unanswered, it is taken, and its old owner works on as a tenant")
	var small: City = make_town()
	hold(small.households[1], "acquisitive")
	FamilyDebts.lend(small)
	small.households[1].value_strengths = {}
	TownLedger.set_share(small.households[0], "food", 0)
	FamilyDebts.get_debts(small)[0]["owed"] = 5.0
	small.construction.day += Calendar.DAYS_PER_YEAR
	FamilyDebts.advance_month(small)
	check(FamilyDebts.get_claims(small).is_empty() and FamilyDebts.get_debts(small).size() == 1, "no one claims a workshop for a few days' food")

func check_the_player() -> void:
	var paid: City = late("acquisitive")
	paid.add_resource("food", 3000, "test")
	var common: int = TownLedger.get_community(paid, "food")
	var owed: int = ceili(FamilyDebts.get_owed_by(paid, paid.households[0].id))
	TownTenure.act(paid, FamilyDebts.get_cards(paid)[0]["buttons"][1]["action"])
	check(FamilyDebts.get_debts(paid).is_empty() and TownLedger.get_community(paid, "food") == common - owed and TownTenure.get_owners(paid, paid.buildings[-1]) == [paid.households[0].id], "the community can pay it")
	var struck: City = late("acquisitive")
	var before: int = struck.households[1].trust
	TownTenure.act(struck, FamilyDebts.get_cards(struck)[0]["buttons"][2]["action"])
	check(FamilyDebts.get_debts(struck).is_empty() and struck.households[1].trust < before, "or the player can forbid it, and the lender minds")
	hold(struck.households[1], "charitable", 1)
	struck.households[1].value_strengths.erase("acquisitive")
	struck.households[1].ties = []
	struck.households[0].ties = []
	struck.households[0].short_today = true
	FamilyDebts.lend(struck)
	check(FamilyDebts.get_debts(struck).is_empty(), "after which those who would have lent hold back")

func check_laws() -> void:
	var town: City = make_town()
	town.laws["book"] = [{"id": "no_seizure", "day": 0, "after": "", "keeper": town.households[3].id}]
	FamilyDebts.lend(town)
	hold(town.households[1], "acquisitive")
	town.households[1].value_strengths.erase("charitable")
	TownLedger.set_share(town.households[0], "food", 0)
	FamilyDebts.get_debts(town)[0]["owed"] = 500.0
	town.construction.day += Calendar.DAYS_PER_YEAR
	FamilyDebts.advance_month(town)
	check(FamilyDebts.get_claims(town).is_empty(), "under the law no workshop is taken for a debt")
	TownLaws.forgive(town)
	check(FamilyDebts.get_debts(town).is_empty(), "and the seventh year clears them all")

func check_ends() -> void:
	var town: City = make_town()
	FamilyDebts.lend(town)
	var heir: Household = town.households[2]
	heir.parent_household_id = town.households[1].id
	town.complete_old_couple_lifecycle(town.households[1])
	check(FamilyDebts.get_debts(town).size() == 1 and int(FamilyDebts.get_debts(town)[0]["lender"]) == heir.id, "a lender's child is owed what the lender was")
	var all: int = total(town)
	town.households[2].parent_household_id = town.households[0].id
	town.complete_old_couple_lifecycle(town.households[0])
	check(FamilyDebts.get_debts(town).is_empty() and total(town) == all, "and a borrower's estate pays first")
