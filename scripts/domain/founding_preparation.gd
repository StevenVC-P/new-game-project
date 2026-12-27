class_name FoundingPreparation
extends RefCounted

# Preparation before founding (owner, 2026-11-09: players decide the trades of their starting
# families as part of preparation). For each founding family the player chooses the trade it comes
# prepared for, or leaves it to the family. A prepared family starts established in that trade and
# weighs it as it weighs a calling (FamilyInitiative.get_work_desire), yielding to hunger as a calling
# does. Its values stay its own, so a family prepared against its calling feels both pulls. Which
# families happen to found the town then decides less, and the player's choice more.

const OWN_CHOICE: String = ""
# The trades a family can come prepared for: those with a hand-work stage that families take up
# themselves (docs/AUTONOMOUS_OCCUPATIONS.md).
const TRADES: Array[String] = ["farm", "woodcutter", "toolmaker", "fisher", "hunter", "herder"]
const TRADE_NAMES: Dictionary = {"": "its own choice", "farm": "farming", "woodcutter": "woodcutting", "toolmaker": "toolmaking", "fisher": "fishing", "hunter": "hunting", "herder": "herding"}
# The family trade (succession, Household.family_trade) each prepared trade belongs to.
const FAMILY_TRADES: Dictionary = {"farm": "farming", "herder": "farming", "woodcutter": "woodcraft", "toolmaker": "toolmaking"}
# Its pull on the family's choice of work: as strong as a calling (FamilyInitiative).
const PREPARED_WEIGHT: float = 3.0

# The town's founders as they would be founded at `tile` from `founding_seed` (City), for the player
# to prepare before founding; the town founded with the same tile and seed has the same families.
# `company`: which company they are (FoundingCompany), {} for founders drawn at random.
static func preview_founders(tile: Vector2i, founding_seed: int, company: Dictionary = {}) -> Array[Household]:
	var preview: City = City.new("Founders", Vector2(tile), City.ROLE_PLAYER, EconomyBalance.FOUNDING_FAMILIES, founding_seed)
	FoundingCompany.shape(preview.households, company, founding_seed)
	return preview.households

# The player's choices, household id -> trade ("" its own choice), applied to a town at founding.
static func apply(city: City, choices: Dictionary) -> void:
	for household: Household in city.households:
		var trade: String = str(choices.get(household.id, OWN_CHOICE))
		if not TRADES.has(trade):
			continue
		household.prepared_trade = trade
		household.proficiency[trade] = maxf(float(household.proficiency.get(trade, 0.0)), HouseholdEconomy.ESTABLISHED)
		if FAMILY_TRADES.has(trade):
			household.family_trade = str(FAMILY_TRADES[trade])

# The next choice after `trade`, for a button that cycles through them.
static func next_choice(trade: String) -> String:
	var choices: Array[String] = [OWN_CHOICE]
	choices.append_array(TRADES)
	return choices[(choices.find(trade) + 1) % choices.size()]

static func get_trade_name(trade: String) -> String:
	return str(TRADE_NAMES.get(trade, trade))

# What the founding window says of the trades chosen, "" when there is nothing to say.
static func get_counsel(choices: Dictionary, families: int) -> String:
	var elsewhere: int = choices.values().filter(func(trade: Variant) -> bool: return str(trade) in ["woodcutter", "toolmaker", "herder"]).size()
	if elsewhere <= EconomyBalance.FOUNDING_OTHER_WORK:
		return ""
	return "%d of %d families would come set to other work than raising food, and hold to it. Small towns founded so often starve in their second year. Left to choose, a family turns to what the town is short of." % [elsewhere, families]

# A founding family in one short line for the founding panel: its life stage, size and callings
# ("Young (4): Soil, Forest").
static func describe_family(household: Household) -> String:
	var callings: Array = CultureEffects.get_callings(household.values)
	var called: String = ", ".join(callings.map(func(c) -> String: return CultureValues.get_display_name(str(c)).trim_prefix("Of the ").trim_prefix("Of "))) if not callings.is_empty() else "no calling"
	return "%s (%d): %s" % [household.lifecycle_stage.get_slice("_", 0).capitalize(), household.total_population, called]

# In a family's choice of work: the trade it came prepared for.
static func add_prepared_term(household: Household, occupation: String, prosperity: float, hard_times: String, terms: Array) -> void:
	if household.prepared_trade != "" and household.prepared_trade == BuildingTiers.get_base_type(occupation):
		terms.append({"weight": PREPARED_WEIGHT * prosperity, "reason": "it came prepared for this work" + hard_times})
