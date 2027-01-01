class_name BuildingTiers
extends RefCounted

# Building tiers (owner decision 2026-10-20).
# Tier 0 is hand work a family can always do: almost free to build, no tool upkeep, about a third
# of tier 1 output. It is a floor so a town that runs out of wood or tools can always restart.
# Tier 1 is the proper holding. A tier 0 building upgrades in place into its tier 1 counterpart
# and shares its footprint and terrain rules, so the upgrade always fits.
#
# Every workplace here with a hand-work stage is work families can choose for themselves
# (FamilyInitiative.get_occupations): a new trade becomes a family's choice by adding its stage here.

const TIER0_TO_TIER1: Dictionary = {
	"hut": "house",
	"forager_garden": "farm",
	"gatherer_camp": "woodcutter",
	"tool_mender": "toolmaker",
	"fish_weir": "fisher",
	"snare_line": "hunter",
	"grazing_pen": "herder",
	# Sprint S4c (owner D6): families take up stone work themselves, prising stone from a deposit by
	# hand before any quarry is built.
	"stone_pit": "quarry",
	# Sprint S5: clay dug and fired in a clamp by hand where it lies, before a brickworks is built.
	"clay_pit": "brickworks",
	# IND1a (meta "ind1_cloth"; Industries): spinning and weaving by the home before a weaver's shed.
	# Families are offered it only under the meta (FamilyInitiative.get_occupations).
	"hand_loom": "weaver",
	# IND1b (meta "ind1_pottery"; Industries): coiled pots fired in an open pit on the clay, before a
	# potter's kiln. Families are offered it only under the meta (FamilyInitiative.get_occupations).
	"firing_pit": "potter",
	# C3a (meta "c3_iron"; IronLine): ore dug and smelted with its own charcoal in a pit hearth by the
	# ore, before a bloomery's shaft furnace. Families are offered it only under the meta.
	"smelting_hearth": "bloomery",
	# C3b (meta "c3_iron_line"; IronLine): ore dug by hand from a pit on the ore before a mine, and wood
	# burnt under earth in a clamp before a collier's hearth. Offered only under the meta.
	"ore_pit": "mine",
	"charcoal_clamp": "collier",
	# The product lines (ProductLines): offered only where a town has them on.
	"whittling_bench": "joiner",
	"hide_rack": "tannery",
	"hand_quern": "miller",
	"coal_pit": "coal_mine",
	"casting_pit": "bronze_foundry",
	"stone_bench": "stoneworks",
	"lime_clamp": "limeworks"
}

const DISPLAY_NAMES: Dictionary = {
	"hut": "Hut",
	"forager_garden": "Forager's Garden",
	"gatherer_camp": "Gatherer's Camp",
	"tool_mender": "Tool Mender",
	"fish_weir": "Fish Weir",
	"snare_line": "Snare Line",
	"grazing_pen": "Grazing Pen",
	"stone_pit": "Stone Pit",
	"clay_pit": "Clay Pit",
	"fisher": "Fisher's Hut",
	"hunter": "Hunter's Lodge",
	"watch_post": "Watch Post",
	"herder": "Herder's Fold",
	"hand_loom": "Hand Loom",
	"weaver": "Weaver's Shed",
	"firing_pit": "Firing Pit",
	"potter": "Potter's Kiln",
	"smelting_hearth": "Smelting Hearth",
	"bloomery": "Bloomery",
	"ore_pit": "Ore Pit",
	"mine": "Mine",
	"charcoal_clamp": "Charcoal Clamp",
	"collier": "Collier's Hearth",
	"well": "Well",
	"meeting_hall": "Meeting Hall",
	"whittling_bench": "Whittling Bench",
	"joiner": "Carpenter",
	"hide_rack": "Hide Rack",
	"tannery": "Tannery",
	"hand_quern": "Hand Quern",
	"miller": "Mill and Bakehouse",
	"coal_pit": "Mining Pit",
	"coal_mine": "Mine",
	"casting_pit": "Casting Pit",
	"bronze_foundry": "Furnace",
	"stone_bench": "Stone Bench",
	"stoneworks": "Stone Yard",
	"lime_clamp": "Lime Clamp",
	"limeworks": "Kiln"
}

static func is_tier0(building_type: String) -> bool:
	return TIER0_TO_TIER1.has(building_type)

# The tier 1 building a type behaves like (itself for anything that is not tier 0).
static func get_base_type(building_type: String) -> String:
	return TIER0_TO_TIER1.get(building_type, building_type)

static func get_upgrade_type(building_type: String) -> String:
	return str(TIER0_TO_TIER1.get(building_type, ""))

# The hand work a tier 1 type starts as ("" when it has none).
static func get_hand_work_type(building_type: String) -> String:
	return _hand_work_of.get(building_type, "")

# {tier 1 type: the hand work it starts as}, turned round once: a realm's towns ask half a million times a month.
static var _hand_work_of: Dictionary = turn_round()

static func turn_round() -> Dictionary:
	var found: Dictionary = {}
	for tier0: String in TIER0_TO_TIER1:
		if not found.has(TIER0_TO_TIER1[tier0]):
			found[TIER0_TO_TIER1[tier0]] = tier0
	return found

static func get_display_name(building_type: String) -> String:
	return str(DISPLAY_NAMES.get(building_type, building_type.capitalize()))
