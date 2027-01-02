class_name EconomyBalance
extends RefCounted

# Every tunable economy number in one place, so balance can be explored by editing this file.
# Check the effect of a change with: res://tests/sim/opening_check.gd (first two years of many towns)
# and res://tests/sim/settlement_growth_run.gd (ten years of one town).
#
# Outputs are per worked day and may be fractional; buildings carry the fraction between days.
#
# 2026-10-20 first balance pass (owner direction: tools are a valuable, slow craft; running short
# should be more common than having too many; every town must be able to get off the ground).
# Previous values: woodcutter 2.0, toolmaker 1.0/day, upkeep every 8-12 days, house 8 wood + 1 tool,
# toolmaker 10 wood + 3 tools, stone and craft buildings 2-3 tools. Results: docs/IMPLEMENTATION_ROADMAP.md.

# --- Founding ---
# Families that found a new town. With one holding per family, this is also the number of
# jobs a new town can fill (two farms, wood, and tools use four).
const FOUNDING_FAMILIES: int = 6
# The founders' stores carry them through their first lean spring (about 25 days of food for
# the founding families; was 60, about 5 days, before the farming year had seasons).
const STARTING_FOOD: int = 300
const STARTING_WOOD: int = 45
const STARTING_TOOLS: int = 14
# What the wagons carry on top of that, one load chosen at founding (FoundingLoad).
const FOUNDING_LOADS: Dictionary = {
	"mixed": {"food": 150, "wood": 25, "tools": 4},
	"grain": {"food": 360},
	"timber": {"wood": 70},
	"tools": {"tools": 20, "wood": 20},
}

# --- Daily output of a holding worked by a two-adult family, before values and upkeep ---
# Since 2026-10-20 a family runs one holding, so these are per family (double the earlier
# per-worker values: a family's total output is unchanged). A family with one working adult
# produces half; older children add the periodic family-support bonus on top.
const FARM_FOOD_PER_DAY: float = 4.0
# The farming year (docs/FIRST_STAGE_LOOP.md, decision 1): a field's daily food by season,
# spring, summer, autumn, winter, as a share of FARM_FOOD_PER_DAY. It averages 1, so a year's
# harvest is unchanged, but most of it comes in summer and autumn and winter lives on stores.
# Tried and measured (docs/FIRST_STAGE_LOOP.md, Milestone Log): 0.4/1.0/2.2/0.4 starved towns
# founded in spring (map luck 32/48); 0.7/1.0/1.6/0.7 with founding stores of 300 still lost 3 of 20
# sensible openings; 0.8/1.0/1.4/0.8 keeps the year's shape and the towns.
const FARM_SEASON_YIELD: Array[float] = [0.8, 1.0, 1.4, 0.8]
# Soil (sprint S12; TownLand): each field tile's fertility, 1 when the land is new to the plough,
# tires while a family crops it (SOIL_TIRING_PER_YEAR of what it has) and recovers toward 1 always
# (SOIL_RECOVERY_PER_YEAR of what it lacks), so cropped without rest it settles near
# RECOVERY / (RECOVERY + TIRING), about 0.62, and land left fallow comes back. A field yields by its
# soil. Judged before any comparison, from unmanured cropping's long decline to a lower steady yield.
const SOIL_TIRING_PER_YEAR: float = 0.12
const SOIL_RECOVERY_PER_YEAR: float = 0.2
# Flocks (sprint S14; TownLand): a herder's fold keeps a flock, FLOCK_START head when it is first
# worked, that breeds in spring and summer (FLOCK_GROWTH_PER_YEAR, logistic) toward what its pasture
# carries, FLOCK_FULL head at full pasture. Its wool follows the flock: HERDER_WOOL_PER_DAY at
# FLOCK_FULL. Each autumn the family keeps FLOCK_CULL_AT of what the pasture carries as breeding stock,
# where a flock grows fastest, and culls the heads above it, each MEAT_PER_HEAD of food (meat, which
# keeps as game does). (First set at 0.85 before any comparison; the rules test showed a flock never
# reached it in six years, since it breeds half the year, so no herder could ever take meat.) Fields within MANURE_REACH of a fold with a
# flock recover their soil MANURE_RECOVERY_FACTOR times as fast. Judged before any comparison: about
# a lamb a ewe a year, half the flock ewes, less losses; a new fold's wool comes over some years.
const FLOCK_START: float = 8.0
const FLOCK_FULL: float = 40.0
const FLOCK_GROWTH_PER_YEAR: float = 0.4
const FLOCK_CULL_AT: float = 0.7
const MEAT_PER_HEAD: int = 12
const MANURE_REACH: int = 4
const MANURE_RECOVERY_FACTOR: float = 1.5
# Felling is winter work: woodcutters fell twice as fast in winter, marked woods or not.
const WINTER_FELLING_FACTOR: float = 2.0
const WOODCUTTER_WOOD_PER_DAY: float = 6.0
# Since sprint S2 a woodcutter's wood is the timber it fells, so winter's faster felling shows in its
# wood: twice the other seasons' pace in winter, the year's total unchanged (spring, summer, autumn,
# winter).
const WOOD_SEASON_YIELD: Array[float] = [0.8, 0.8, 0.8, 1.6]

# --- Winter fuel (TownFuel, sprint S3) ---
# A season's warmth is the site's climate temperature (0 to 1; temperate is about 0.55) plus
# SEASON_TEMPERATURE_OFFSET (spring, summer, autumn, winter). Below HEATING_BELOW_TEMPERATURE a
# hearth burns wood: FUEL_PER_PERSON_DAY at full cold (0 warmth), less the milder it is. So a
# temperate town heats in winter only, a cold one from autumn to spring, a tropical one never: a
# family of four burns about 0.4 wood a day in a temperate winter and 0.9 in a cold one. Families
# in temporary shelter or a hut burn ROUGH_SHELTER_FUEL_FACTOR as much. A family short of fuel
# loses one working day in COLD_SKIP_TICK_INTERVAL (on other days than hunger's), and
# HARDSHIP_COLD_DAYS cold days in a month are COLD_HARDSHIP_POINTS of hardship, half of hunger's.
const SEASON_TEMPERATURE_OFFSET: Array[float] = [0.0, 0.2, 0.0, -0.25]
const HEATING_BELOW_TEMPERATURE: float = 0.5
const FUEL_PER_PERSON_DAY: float = 0.25
const ROUGH_SHELTER_FUEL_FACTOR: float = 1.5
const COLD_SKIP_TICK_INTERVAL: int = 4
const HARDSHIP_COLD_DAYS: int = 10
const COLD_HARDSHIP_POINTS: int = 1
# While hearths burn, workshops and builders leave this many days of the hearths' wood in store.
const FUEL_RESERVE_DAYS: float = 5.0

# --- Weather (TownWeather) ---
# Odds in a hundred for each season (spring, summer, autumn, winter); the rest are fair. Weighed so that over many
# years the good seasons give back what the bad ones take (tests/weather_validation.gd holds them to it).
const WEATHER_ODDS: Array[Dictionary] = [
	{"late_frost": 12, "early_spring": 20},
	{"drought": 10, "wet_summer": 10, "kind_summer": 32},
	{"storms": 12, "golden_autumn": 28},
	{"hard_winter": 18, "mild_winter": 18},
]
# Summers in a nation: one whose harvests failed had one of these; in an ordinary year, these.
const WEATHER_FAILED_SUMMER: Dictionary = {"drought": 60, "wet_summer": 40}
const WEATHER_ORDINARY_SUMMER: Dictionary = {"drought": 5, "wet_summer": 5, "kind_summer": 39}
# What fields and gardens bring in, against a fair season.
const WEATHER_CROPS: Dictionary = {
	"flood": 0.9, "late_frost": 0.6, "early_spring": 1.24, "drought": 0.5, "wet_summer": 0.7, "kind_summer": 1.25, "storms": 0.65, "golden_autumn": 1.15,
}
# A field within this many tiles of running water loses this part of what a drought takes elsewhere, and keeps this
# part of what a wet summer leaves elsewhere.
const WEATHER_WATER_REACH: int = 2
const WEATHER_WATER_SPARES: float = 0.4
const WEATHER_WATER_DROWNS: float = 0.75
# A flood is on the fields by the water, and hardly on the others.
const WEATHER_FLOOD_DROWNS: float = 0.6
# Climate moisture (0 to 1) under which a wet summer is a blessing, and over which a drought does little.
const WEATHER_DRY_LAND: float = 0.35
const WEATHER_WET_LAND: float = 0.75
# Against the season's usual warmth (SEASON_TEMPERATURE_OFFSET).
const WEATHER_WARMTH: Dictionary = {"hard_winter": -0.12, "mild_winter": 0.12}
# The side of the country that shares its weather, in world tiles, and how long before a season its signs show.
const WEATHER_COUNTRY_TILES: int = 256
const WEATHER_SIGN_DAYS: int = 30
# From the start of spring to the end of harvest: the nation takes stock after it.
const WEATHER_MONTHS_TO_HARVEST: int = 9
# How often a true sign is seen, and a false one, in a hundred, by who reads them.
const WEATHER_SIGNS: Dictionary = {"omen_watchers": {"true": 90, "false": 25}, "soil": {"true": 75, "false": 8}, "others": {"true": 50, "false": 8}}
# Everyone out to save the crops: the part of the loss saved, and what other work still brings in meanwhile.
const WEATHER_SAVED: float = 0.35
const WEATHER_HANDS_LEFT: float = 0.85
# The rites' food for each person, and how families take each answer (steps of trust in the leaders).
const WEATHER_RITES_FOOD: float = 1.0
const WEATHER_FELT_MOST: float = 0.6
const WEATHER_FELT: Dictionary = {
	"save": {"communal_labor": 0.4, "sharing": 0.3, "pragmatic": 0.2, "solitary": -0.4, "each_to_their_own": -0.3, "leisurely": -0.2},
	"rites": {"devout": 0.5, "omen_watchers": 0.4, "ancestral": 0.3, "festive": 0.2, "worldly": -0.4, "pragmatic": -0.3, "thrifty": -0.2},
	"leave": {"self_reliant": 0.3, "each_to_their_own": 0.3, "communal_labor": -0.3, "sharing": -0.2, "devout": -0.2},
}

# --- Mood (TownMood): what families do about leaders they trust or resent ---
# How far a step of trust moves how hard a family works (a stage of effort is 1.0, EFFORT_STAGE_SCORES), and what a
# strength of each value adds to that.
const MOOD_WORK_WEIGHT: float = 0.35
const MOOD_WORK_LEANS: Dictionary = {"self_governing": 0.1, "free_spirited": 0.05, "egalitarian": 0.05, "deferential": -0.1, "industrious": -0.05}
# The part of the families that has lost faith at which the town grumbles, is angry and is defiant; a family that only
# doubts counts MOOD_DOUBT_COUNTS of one.
const MOOD_STAGES: Array[float] = [0.2, 0.35, 0.55]
const MOOD_DOUBT_COUNTS: float = 0.5
# Hungry this many days in a month while the common store holds this many days of food is a grudge; a month without
# hardship mends a little of one.
const MOOD_HUNGRY_DAYS: int = 8
const MOOD_PLENTY_DAYS: float = 20.0
const MOOD_HUNGER_GRUDGE: float = 0.4
const MOOD_MENDS: float = 0.05
const MOOD_CAUSE_WORTH_NAMING: float = 0.5
# A demand waits a season; after it is settled there is none for a while.
const MOOD_DEMAND_MONTHS: int = 3
const MOOD_QUIET_MONTHS: int = 9
# Opened stores: this part of the community's food beyond so many days of the town's eating.
const MOOD_STORES_KEEP_DAYS: float = 30.0
const MOOD_STORES_PART: float = 0.5
const MOOD_GRANTED: float = 1.0
const MOOD_MINDED: float = 0.25
const MOOD_REFUSED: float = 0.4
const MOOD_IGNORED: float = 0.6
# Steps the community's take falls when defiant families stop paying (COMPACT_RATE_STEP each).
const MOOD_TAKEN_STEPS: int = 3

# --- Tenure (TownTenure): who owns the workshops ---
# The part of a working family's own goods that goes to the family it rents from, to the town, and to each partner.
const TENURE_RENT: float = 0.2
const TENURE_TOWN_PART: float = 0.15
const TENURE_PARTNER_PART: float = 0.1
const TENURE_MOST_PARTNERS: int = 3
# A workshop's price in food, as a part of the worth of what went into it; a hungry owner takes less.
const TENURE_PRICE: float = 0.6
const TENURE_LEAST_PRICE: int = 20
const TENURE_HUNGRY_DAYS: int = 8
const TENURE_HUNGRY_PRICE: float = 0.4
const TENURE_BUYER_KEEPS_DAYS: float = 60.0
const TENURE_TOWN_KEEPS_DAYS: float = 45.0
# Who buys, who joins a partnership, and who minds working in another's shop, by a strength of each value.
const TENURE_BENCH_WANTS: float = 1.0
const TENURE_BUYS_ABOVE: float = 0.6
const TENURE_BUYS: Dictionary = {"acquisitive": 0.4, "private_holdings": 0.3, "landholding": 0.3, "daring": 0.1, "common_stores": -0.4, "egalitarian": -0.3, "simple_living": -0.2}
const TENURE_JOINS: Dictionary = {"communal_labor": 0.5, "sharing": 0.3, "common_stores": 0.3, "egalitarian": 0.2, "close_knit": 0.1, "solitary": -0.5, "private_holdings": -0.4, "self_reliant": -0.3, "each_to_their_own": -0.3, "keepers_of_craft": -0.1}
const TENURE_JOINS_ABOVE: float = 0.4
const TENURE_TENANT_WEARS: float = 0.1
const TENURE_TENANT_LEANS: Dictionary = {"self_governing": 0.15, "private_holdings": 0.1, "egalitarian": 0.1, "proud": 0.1, "deferential": -0.1, "hierarchical": -0.05}
const TENURE_OWN_DRAWS: float = 0.4
# What each way means to those who hold each value, in trust for a change of way.
const TENURE_FELT: Dictionary = {
	"families": {"private_holdings": 0.2, "acquisitive": 0.15, "self_reliant": 0.1, "self_governing": 0.1, "common_stores": -0.15, "egalitarian": -0.1},
	"town": {"common_stores": 0.2, "deferential": 0.15, "lawful": 0.05, "private_holdings": -0.2, "self_governing": -0.15, "free_spirited": -0.1},
	"neighbours": {"communal_labor": 0.2, "sharing": 0.15, "egalitarian": 0.1, "close_knit": 0.05, "solitary": -0.2, "acquisitive": -0.1, "hierarchical": -0.1},
}
const TENURE_FELT_MOST: float = 0.8
const TENURE_LIMIT_FELT: Dictionary = {"egalitarian": 0.2, "common_stores": 0.1, "sharing": 0.1, "acquisitive": -0.2, "private_holdings": -0.15, "hierarchical": -0.1}
const TENURE_TAKEN: float = 0.5
# The town takes the question up again after so many months; it is asked about a great landlord no oftener than this.
const TENURE_SETTLED_MONTHS: int = 24
const TENURE_ASK_MONTHS: int = 36
const TENURE_LANDLORD_LETS: int = 2

# Estates (Inheritance). Beliefs that keep a home whole against those that share it out; how little a child may lean
# toward keeping it whole and still mind being passed over; the least, in food, worth bringing to the player, and how
# long they wait for an answer; what an answer does to trust; and how many children may hold one workshop together.
const ESTATE_LEANS: Dictionary = {"fathers_line": 0.8, "mothers_line": 0.8, "strongest_line": 1.0, "elder_reverence": 0.4, "hierarchical": 0.4, "traditionalist": 0.3, "ancestral": 0.3, "private_holdings": 0.2,
	"egalitarian": -0.8, "sharing": -0.5, "leave_the_nest": -0.4, "youth_ascendant": -0.3, "charitable": -0.2, "common_stores": -0.3, "many_children": -0.2}
const ESTATE_ACCEPTS: float = 0.5
const ESTATE_QUARREL_WORTH: float = 80.0
const ESTATE_WAIT_DAYS: int = 60
const ESTATE_TRUST: float = 1.0
const ESTATE_PARTNERS: int = 3

# The part of a town's families that must go without before the town itself is hungry (TownCommons.is_town_hungry).
const TOWN_HUNGRY_PART: float = 0.15

# When more of a good is a glut (FamilyMarket.get_glut_pace): more in store than GLUT_FLOOR and GLUT_DAYS of its use.
# At twice that, those who make it work at GLUT_LEAST of their pace.
const GLUT_FLOOR: float = 200.0
const GLUT_DAYS: int = 360
const GLUT_LEAST: float = 0.15

# --- Charter (TownCharter): the aims a town swears to, and what keeping or breaking them does to trust ---
# The woods the charter speaks of: so many tiles each way from the first store.
const CHARTER_WOODS_REACH: int = 14
const CHARTER_OFFERS: int = 6
const CHARTER_LEAST: int = 2
const CHARTER_MOST_AT_FIRST: int = 3
const CHARTER_MOST: int = 5
const CHARTER_WAIT_DAYS: int = 90
# Times how much a family cares (at most CHARTER_FEELS_MOST); those who don't care either way feel a little.
const CHARTER_FEELS_MOST: float = 1.0
const CHARTER_SWORN: float = 0.3
const CHARTER_KEPT: float = 0.4
const CHARTER_KEPT_OTHERS: float = 0.05
const CHARTER_BROKEN: float = 0.6
const CHARTER_BROKEN_OTHERS: float = 0.1
const CHARTER_STRUCK: float = 0.5
# Kept so many years running it is known elsewhere, and draws people; broken so many it is a dead letter.
const CHARTER_KNOWN_YEARS: int = 5
const CHARTER_DRAW: int = 4
const CHARTER_DEAD_YEARS: int = 3
const CHARTER_GENERATION_YEARS: int = 20
const CHARTER_MASTER: float = 0.9
const CHARTER_TRADES_FIRST: int = 4
const CHARTER_TRADES_MOST: int = 12

# --- Hired hands (HiredHands): hungry families that work for others' food ---
# Half its day for a day's food. What its hands add to the host's workplace: less than its own would make, untrained.
const HIRED_SHARE: float = 0.5
const HIRED_ADDS: float = 0.35
# A family goes hungry this many days in a month before it asks, by what it holds.
const HIRED_PRIDE_DAYS: float = 3.0
const HIRED_PRIDE: Dictionary = {"self_reliant": 1.5, "proud": 1.5, "self_governing": 1.0, "solitary": 0.5, "adaptable": -1.0, "deferential": -1.0, "pragmatic": -1.0, "communal_labor": -1.0}
# A host has this many days of its own food in store, and sends a family home when it falls to so many; a family goes
# home when it has so many days of its own.
const HIRED_HOST_NEEDS_DAYS: float = 40.0
const HIRED_HOST_KEEPS_DAYS: float = 20.0
const HIRED_UNTIL_DAYS: float = 20.0
const HIRED_MOST: int = 2
# Who takes a family on (above 0 does).
const HIRED_HOST_WANTS: float = 0.5
const HIRED_HOSTS: Dictionary = {"charitable": 0.4, "sharing": 0.3, "welcoming": 0.2, "hierarchical": 0.3, "acquisitive": 0.2, "industrious": 0.1, "solitary": -0.5, "each_to_their_own": -0.4, "clannish": -0.2, "egalitarian": -0.2}
const HIRED_TIE: float = 0.3
const HIRED_KIN: float = 1.0
const HIRED_NO_WORK: float = 0.6
# After so long it is remembered, well or badly by what the family and its host hold.
const HIRED_REMEMBERED_DAYS: int = 20
const HIRED_FELT: float = 0.2
const HIRED_FELT_LEANS: Dictionary = {"deferential": 0.2, "communal_labor": 0.2, "adaptable": 0.1, "proud": -0.3, "self_governing": -0.2, "egalitarian": -0.2, "self_reliant": -0.2}
const HIRED_KIND: Dictionary = {"charitable": 0.3, "sharing": 0.2, "fair_dealers": 0.1, "hierarchical": -0.2, "acquisitive": -0.2}
const HIRED_STANDING: float = 0.3

# The founders who may come set to other work before the founding window warns that too few raise food. Towns founded
# with two at the bench and the axe starved in their second year (docs/M1_BALANCE.md, section 8).
const FOUNDING_OTHER_WORK: int = 1

# Family debts (FamilyDebts). A family hungry this many days asks for this many days' food, if its beliefs let it. A
# lender keeps so many days for itself; what it believes says whether it lends, what it asks over what it gave, and
# whether it lets a late debt go.
const DEBT_PRIDE_DAYS: float = 2.0
const DEBT_DAYS: float = 30.0
const DEBT_LENDER_KEEPS_DAYS: float = 60.0
const DEBT_BORROWS: Dictionary = {"self_reliant": -0.5, "proud": -0.3, "simple_living": -0.2, "honor_bound": 0.1, "pragmatic": 0.2, "daring": 0.2, "self_governing": 0.1, "communal_labor": -0.1}
const DEBT_WANTS: float = 0.1
const DEBT_LENDS: Dictionary = {"charitable": 0.4, "sharing": 0.3, "acquisitive": 0.3, "coin_minded": 0.2, "fair_dealers": 0.2, "welcoming": 0.1, "each_to_their_own": -0.4, "hard_money": -0.1, "clannish": -0.2, "cautious": -0.2}
const DEBT_KIN: float = 0.5
const DEBT_RATE: float = 0.2
const DEBT_RATE_MOST: float = 0.6
const DEBT_KIN_RATE: float = 0.2
const DEBT_FAIR_RATE: float = 0.2
const DEBT_ASKS: Dictionary = {"acquisitive": 0.15, "hagglers": 0.1, "coin_minded": 0.1, "private_holdings": 0.05, "charitable": -0.2, "sharing": -0.15, "fair_dealers": -0.05, "devout": -0.1}
# It pays each month this part of what it holds past so many days of its own food. A year late, a lender this mild
# forgives; another claims the workshop if the debt is worth this part of it, and gives up after so many years.
const DEBT_KEEPS_DAYS: float = 45.0
const DEBT_PAYS: float = 0.5
const DEBT_FORGIVES: Dictionary = {"charitable": 0.4, "sharing": 0.3, "devout": 0.2, "egalitarian": 0.2, "close_knit": 0.1, "acquisitive": -0.4, "hard_money": -0.3, "coin_minded": -0.2, "honor_bound": -0.2}
const DEBT_FORGIVES_ABOVE: float = 0.3
const DEBT_CLAIM_WORTH: float = 0.5
const DEBT_CLAIM_DAYS: int = 30
const DEBT_YEARS_MOST: int = 3
const DEBT_TRUST: float = 1.0
# How long, and how much, a claim the player forbade makes everyone slower to lend.
const DEBT_SHAKEN_DAYS: int = 720
const DEBT_SHAKEN: float = 0.6

# --- Fatal hardship (HouseholdMortality, sprint S3b) ---
# A month is severe when a family went hungry, or its hearth cold, on HARDSHIP_SEVERE_DAYS or more
# of its days. After HARDSHIP_SUSTAINED_MONTHS severe months running, each further month risks a
# death: HARDSHIP_DEATH_CHANCE_PER_MONTH for each month from then, for a family of
# STARTING_HOUSEHOLD_POPULATION_FOR_RISK (more for a larger one), up to HARDSHIP_DEATH_CHANCE_MAX;
# cold without a proper home is ROUGH_SHELTER_COLD_RISK as deadly. So a family of four starving
# two months running risks 6% that month, 12% the next, and so on.
const HARDSHIP_SEVERE_DAYS: int = 20
const HARDSHIP_SUSTAINED_MONTHS: int = 2
const HARDSHIP_DEATH_CHANCE_PER_MONTH: float = 0.06
const HARDSHIP_DEATH_CHANCE_MAX: float = 0.35
const STARTING_HOUSEHOLD_POPULATION_FOR_RISK: int = 4
const ROUGH_SHELTER_COLD_RISK: float = 1.5
const TOOLMAKER_TOOLS_PER_DAY: float = 1.0
# Wood the toolmaker consumes for each tool it makes.
const TOOLMAKER_WOOD_PER_TOOL: int = 2
const EXPANDED_GOODS_PER_DAY: float = 2.0
# What each workplace makes and the inputs it uses per unit made (tier 0 uses its tier 1 type's).
const PRODUCTION: Dictionary = {
	"farm": {"output": "food", "inputs": {}},
	"woodcutter": {"output": "wood", "inputs": {}},
	"toolmaker": {"output": "tools", "inputs": {"wood": TOOLMAKER_WOOD_PER_TOOL}},
	"quarry": {"output": "stone_blocks", "inputs": {}},
	"stonecutter": {"output": "cut_stone", "inputs": {"stone_blocks": 1}},
	"brickworks": {"output": "bricks", "inputs": {"wood": 1}},
	"lime_kiln": {"output": "lime", "inputs": {"stone_blocks": 1, "wood": 1}},
	"mortar_yard": {"output": "mortar", "inputs": {"lime": 1, "stone_blocks": 1}},
	"mason_yard": {"output": "masonry", "inputs": {"cut_stone": 1, "mortar": 1}},
	"sculptor": {"output": "statues", "inputs": {"cut_stone": 1, "tools": 1}},
	"carver": {"output": "carved_goods", "inputs": {"wood": 1, "tools": 1}},
	"tileworks": {"output": "tiles", "inputs": {"bricks": 1, "wood": 1}},
	"paver_yard": {"output": "paving_stones", "inputs": {"stone_blocks": 1}},
	"fisher": {"output": "food", "inputs": {}},
	"hunter": {"output": "food", "inputs": {}},
	"herder": {"output": "wool", "inputs": {}},
	# IND1a (meta "ind1_cloth"; Industries): spinning folded into the weaver's rate.
	"weaver": {"output": "clothing", "inputs": {"wool": WEAVER_WOOL_PER_CLOTHING}},
	# IND1b (meta "ind1_pottery"; Industries): clay from the deposit underfoot (TownDeposits) and a
	# wood for each firing.
	"potter": {"output": "pottery", "inputs": {"wood": POTTER_WOOD_PER_POT}},
	# C3a (meta "c3_iron"; IronLine): the bloomery digs its ore and burns its own charcoal
	# (IronLine.self_supply), so it draws nothing from the store. C3b gives it bought ore and charcoal.
	"bloomery": {"output": "iron", "inputs": {}},
	# C3b (meta "c3_iron_line"; IronLine): the mine digs the iron deposit underfoot (TownDeposits); the
	# collier fells its own wood (IronLine.burn). The bloomery's bought inputs are BLOOMERY_BOUGHT_INPUTS,
	# drawn only while it can (IronLine.buys_inputs), so its chain above stays C3a's.
	"mine": {"output": "ore", "inputs": {}},
	"collier": {"output": "charcoal", "inputs": {}},
	# The product lines: the good each trade is known by; what it uses is in LINE_RECIPES.
	"joiner": {"output": "baskets", "inputs": {}},
	"tannery": {"output": "leather", "inputs": {}},
	"miller": {"output": "flour", "inputs": {}},
	"coal_mine": {"output": "coal", "inputs": {}},
	"bronze_foundry": {"output": "bronze", "inputs": {}},
	"stoneworks": {"output": "cut_stone", "inputs": {}},
	"limeworks": {"output": "lime", "inputs": {}}
}
# Working adults in the family the output values above assume.
const FULL_FAMILY_WORKING_ADULTS: float = 2.0

# --- Building tiers (scripts/domain/building_tiers.gd) ---
# Tier 0 hand work produces this fraction of its tier 1 counterpart and needs no tool upkeep.
const TIER0_OUTPUT_FRACTION: float = 1.0 / 3.0
# What a proper workplace makes when its tools are worn out and it makes do with mended ones: enough that a family on a
# field still eats, and too little for anyone else to live on it (City.get_pace_without_tools).
const MAKING_DO_PACE: float = 0.6
# Families living in tier 0 housing (huts, temporary shelter) for longer than this start to
# accumulate hardship, scaled by their Home and Place values.
const ROUGH_HOUSING_GRACE_MONTHS: int = 6

# --- Food ---
# One unit of food feeds this many people per day.
const PEOPLE_FED_PER_FOOD: int = 2

# --- Upkeep: every interval a workplace consumes tools, or loses condition without them ---
# Each new or newly upgraded workplace needs no tools for this long. 60 days gives about 3
# minutes at 1x to get a toolmaker running (owner decision 2026-10-20). Counted per building
# since 2026-10-27 (docs/FIRST_STAGE_LOOP.md, decision 2): a town-wide grace from founding left
# workplaces built later with little or none, and towns fell off the tool cliff at random.
const MAINTENANCE_GRACE_DAYS: int = 60
const MAINTENANCE_TOOL_COST: int = 1
const MAINTENANCE_INTERVAL_DAYS: Dictionary = {
	"farm": 24,
	"woodcutter": 20,
	"toolmaker": 16
}
const MAINTENANCE_INTERVAL_DEFAULT_DAYS: int = 20

# --- Influence prototype (docs/FAMILY_INFLUENCE_PROTOTYPE.md) ---
# What the stores always keep back from families' own workplace projects: wood for homes and
# workshops (as FamilyDevelopment keeps for homes), and tools for every proper workplace's upkeep
# for about two intervals, so families investing on their own cannot empty the tool store.
const INFLUENCE_WOOD_RESERVE: int = 10
const INFLUENCE_TOOL_RESERVE_MIN: int = 4
const INFLUENCE_TOOL_RESERVE_PER_WORKPLACE: int = 2

# --- Construction costs ---
const BUILD_COSTS: Dictionary = {
	"hut": {},
	"forager_garden": {},
	"gatherer_camp": {},
	"stone_pit": {},
	"clay_pit": {},
	"tool_mender": {},
	"fish_weir": {},
	"snare_line": {},
	"grazing_pen": {},
	"hand_loom": {},
	"firing_pit": {},
	# C3a: a hand smelting hearth, a pit and clay shaft dug by the ore.
	"smelting_hearth": {},
	# C3b: an ore pit dug by hand on the ore, and an earth clamp of stacked wood in the woods.
	"ore_pit": {},
	"charcoal_clamp": {},
	"house": {"wood": 6, "tools": 0},
	"farm": {"wood": 4, "tools": 1},
	"woodcutter": {"wood": 6, "tools": 1},
	"toolmaker": {"wood": 10, "tools": 0},
	"quarry": {"wood": 6, "tools": 1},
	"stonecutter": {"wood": 8, "tools": 1},
	"brickworks": {"wood": 8, "tools": 1},
	"lime_kiln": {"wood": 10, "tools": 1},
	"mortar_yard": {"wood": 8, "tools": 1},
	"mason_yard": {"wood": 10, "tools": 2},
	"sculptor": {"wood": 8, "tools": 2},
	"carver": {"wood": 8, "tools": 1},
	"tileworks": {"wood": 8, "tools": 1},
	"paver_yard": {"wood": 8, "tools": 1},
	"storehouse": {"wood": 8, "tools": 0},
	"fisher": {"wood": 4, "tools": 0},
	"hunter": {"wood": 5, "tools": 1},
	"watch_post": {"wood": 6, "tools": 1},
	"herder": {"wood": 6, "tools": 0},
	"weaver": {"wood": 6, "tools": 1},
	# IND1b: a wheel and an updraft kiln.
	"potter": {"wood": 8, "tools": 1},
	# C3a: a bloomery's shaft furnace, bellows house and forge (TOOLS_LINE_BRIEF).
	"bloomery": {"wood": 10, "tools": 1},
	# C3b: a timbered mine shaft with its windlass, and a collier's hearth with its hut and stacks, as a
	# quarry and a woodcutter's.
	"mine": {"wood": 6, "tools": 1},
	"collier": {"wood": 6, "tools": 1},
	# URB1a: a timber-lined well (stone-lined under the player's stone material).
	"well": {"wood": 4, "tools": 0},
	# POL1b: the meeting hall, the commons where the village's by-laws are kept (TownPolicies). A
	# timber hall half again a storehouse's timber, and a tool for its door and benches.
	"meeting_hall": {"wood": 12, "tools": 1},
	# The product lines (ProductLines).
	"whittling_bench": {},
	"joiner": {"wood": 8, "tools": 1},
	"hide_rack": {},
	"tannery": {"wood": 8, "tools": 1},
	"hand_quern": {},
	"miller": {"wood": 8, "tools": 1},
	"coal_pit": {},
	"coal_mine": {"wood": 8, "tools": 1},
	"casting_pit": {},
	"bronze_foundry": {"wood": 8, "tools": 1},
	"stone_bench": {},
	"stoneworks": {"wood": 8, "tools": 1},
	"lime_clamp": {},
	"limeworks": {"wood": 8, "tools": 1}
}

# --- Construction (docs/TOWN_BUILDING_MODEL.md) ---
# Work to raise a building, in family-days: one two-adult family working a whole day. Builders
# first carry the materials from a store to the site, then build; carrying is extra work that
# grows with distance (see Logistics below).
const BUILD_WORK_DAYS: Dictionary = {
	"hut": 3.0,
	"forager_garden": 2.0,
	"gatherer_camp": 2.0,
	"stone_pit": 3.0,
	"clay_pit": 3.0,
	"tool_mender": 3.0,
	"fish_weir": 2.0,
	"snare_line": 2.0,
	"grazing_pen": 3.0,
	"hand_loom": 2.0,
	"firing_pit": 3.0,
	"smelting_hearth": 3.0,
	"house": 8.0,
	"farm": 6.0,
	"woodcutter": 6.0,
	"toolmaker": 10.0,
	"storehouse": 8.0,
	"fisher": 4.0,
	"hunter": 5.0,
	"watch_post": 5.0,
	"herder": 5.0,
	"well": 4.0,
	"meeting_hall": 12.0,
	"bloomery": 8.0,
	"ore_pit": 3.0,
	"charcoal_clamp": 2.0,
	"mine": 8.0,
	"collier": 6.0,
	"whittling_bench": 3.0,
	"joiner": 8.0,
	"hide_rack": 3.0,
	"tannery": 8.0,
	"hand_quern": 3.0,
	"miller": 8.0,
	"coal_pit": 3.0,
	"coal_mine": 8.0,
	"casting_pit": 3.0,
	"bronze_foundry": 8.0,
	"stone_bench": 3.0,
	"stoneworks": 8.0,
	"lime_clamp": 3.0,
	"limeworks": 8.0
}
const BUILD_WORK_DEFAULT_DAYS: float = 12.0
# An upgrade in place reuses the site, so it takes this share of building the tier 1 type new.
const UPGRADE_WORK_FRACTION: float = 0.75
const STALLED_SITE_DAYS: int = 360
const ROAD_WORK_DAYS_PER_TILE: float = 0.25
# Families that can work one site at once.
const MAX_CREW_TIER0: int = 2
const MAX_CREW: int = 3
# A family that works a holding can still give this share of its day to its own home or to tier 0
# hand work, at the same cost to its holding's output that day.
const SPARE_TIME_SHARE: float = 0.2
# Household social model: a family working long days gives that share out of its rest instead,
# and a month with OVERWORK_WEEKS such weeks is a month's hardship of OVERWORK_HARDSHIP_POINTS.
const OVERWORK_WEEKS: int = 3
const OVERWORK_HARDSHIP_POINTS: int = 1

# --- Logistics (docs/TOWN_BUILDING_MODEL.md) ---
# Goods move between workplaces and stores on foot. Distances are in effort-tiles: a tile of open
# ground is 1, a road tile ROAD_EFFORT, yards and fields BUILT_EFFORT, and water cannot be
# crossed. Other ground is its terrain times its cover: rock (ROUGH_EFFORT) or sloping hill land
# (HILL_EFFORT), times WOODS_EFFORT under trees, so a wooded hillside costs 2.8. A family covers
# DAY_EFFORT_TILES in a working day and carries CARRY_LOAD units a trip.
const DAY_EFFORT_TILES: float = 500.0
const CARRY_LOAD: float = 5.0
const ROAD_EFFORT: float = 0.5
const BUILT_EFFORT: float = 2.0
const ROUGH_EFFORT: float = 3.0
const HILL_EFFORT: float = 1.4
const WOODS_EFFORT: float = 2.0
# Travel (hauling plus walking to work) never takes more than this share of a family's day.
const MAX_TRAVEL_SHARE: float = 0.6
# Each unit carried also takes a moment to load and stack, however short the trip.
const HANDLING_DAYS_PER_UNIT: float = 0.01

# --- Paths (docs/TOWN_BUILDING_MODEL.md, Paths) ---
# Nobody builds paths: ground people walk often wears into a trail, then a path, and both make
# that ground quicker to cross. Every trip a family makes over a tile adds 1 wear; wear fades by
# PATH_WEAR_DECAY a day (grass grows back over about two months untrodden), so a tile settles at
# about 60 times its daily trips. A tile becomes a trail at TRAIL_WEAR and a path at PATH_WEAR,
# and falls back a level only below half of that, so a path does not flicker at the threshold.
# A family walking to work and back (2 trips a day) wears a trail in about a month; a path needs
# more than 2.5 trips a day, so it forms where routes share ground or goods are carried.
const PATH_WEAR_DECAY: float = 1.0 / 60.0
# Trails and paths come and go once in so many days, and people then look again for their easiest way.
const PATHS_SETTLE_DAYS: int = 7
const TRAIL_WEAR: float = 40.0
const PATH_WEAR: float = 150.0
# Share of the ground's effort left on a trail and on a path (open ground 1.0 becomes 0.85 and
# 0.65; woods and rock keep their extra cost in proportion). Built roads stay quickest.
const TRAIL_EFFORT_FACTOR: float = 0.85
const PATH_EFFORT_FACTOR: float = 0.65
# Ground in woods (every tile beside it wooded) wears at this share of the rate, and never past a
# trail: wear never fells a tree. The strips between buildings never pass a trail either.
const FOREST_WEAR_FACTOR: float = 0.5

# --- Land (docs/FIRST_STAGE_LOOP.md, Geography Shapes The Town; TownLand) ---
# Food from the land rather than fields. A fisher's hut on a bank catches FISHER_FOOD_PER_DAY when
# FISHER_FULL_WATER_TILES of water lie within FISHER_REACH of it, all year; a hunter's lodge brings
# in HUNTER_FOOD_PER_DAY when HUNTER_FULL_WOODS_TILES of woods lie within HUNTER_REACH, more in
# autumn and winter, and less as the woods around it are felled. Less water or woods, less food,
# down to nothing: there is no floor (S13; owner, 2026-11-07, no guarantees). A farm
# (FARM_FOOD_PER_DAY on average) yields more but needs farmland and follows the farming year.
const FISHER_FOOD_PER_DAY: float = 4.0
const FISHER_REACH: int = 3
const FISHER_FULL_WATER_TILES: int = 12
const HUNTER_FOOD_PER_DAY: float = 3.5
const HUNTER_REACH: int = 6
const HUNTER_FULL_WOODS_TILES: int = 40
const HUNT_SEASON_YIELD: Array[float] = [0.9, 0.8, 1.2, 1.1]
# Food kinds (sprint S10; TownFood). Each workplace's food is of a kind, and each kind spoils by its
# share a day in the store, judged before any comparison from how such food keeps: grain about 10% a
# year (damp, rodents), vegetables and pulses about half in 230 days, fish and game dried or smoked
# about half in 115. What leaves the store goes from the most perishable first.
const FOOD_KIND_OF: Dictionary = {"farm": "grain", "forager_garden": "vegetables", "fisher": "fish", "hunter": "game", "herder": "meat"}
const FOOD_SPOIL_PER_DAY: Dictionary = {"grain": 0.0003, "vegetables": 0.003, "fish": 0.006, "game": 0.006, "meat": 0.006, "salted_fish": 0.0006, "butter": 0.003, "pickles": 0.001, "fruit": 0.004, "bread": 0.003, "cheese": 0.001, "preserves": 0.0008}
# Food kept under a storehouse's roof, raised and dry, spoils at this share of the open rate, up to
# STOREHOUSE_FOOD_KEPT a storehouse (judged 2026-11-08, before any comparison: the answer to S10's
# spoilage the player can build; docs/PLAYER_AUTHORITY_INVESTIGATION.md, change 4).
const STOREHOUSE_SPOIL_FACTOR: float = 0.4
const STOREHOUSE_FOOD_KEPT: float = 600.0
# In the whole world (TownFood.ROTS) grain with no roof over it spoils this many times as fast: a third or more of a heap
# in a year, to damp, sprouting, birds and rats. A home's loft keeps this much dry, and a storehouse this much.
const FOOD_OPEN_GRAIN: float = 5.0
const FOOD_LOFT_KEEPS: float = 45.0
const FOOD_STOREHOUSE_KEEPS: float = 1500.0
# The town is told when a season's rot would have fed it this many days.
const FOOD_ROT_TOLD_DAYS: float = 6.0
const FOOD_EATEN_FIRST: Array[String] = ["fish", "game", "meat", "fruit", "vegetables", "bread", "butter", "pickles", "cheese", "preserves", "salted_fish", "grain"]
# The product lines' foods: they join a town's food_mix only once it has some (TownFood.reconcile), so
# a town with the lines off is saved exactly as before.
const LINE_FOODS: Array[String] = ["fruit", "bread", "butter", "pickles", "cheese", "preserves", "salted_fish"]

# Fish and game stocks (sprint S13; TownLand): the town's fish and game, each a share of what its
# water and woods can hold, regrow logistically (FISH_GROWTH_PER_YEAR, GAME_GROWTH_PER_YEAR at half
# stock) and fall by every catch; a stock of 0 recovers only from beyond the town's reach
# (STOCK_INFLOW_PER_YEAR of what is missing). A fisher's and hunter's yield follows the stock.
# Capacities were set before any comparison, from the yields above: one full-reach fisher per
# FISHER_FULL_WATER_TILES of water, or hunter per HUNTER_FULL_WOODS_TILES of woods, takes the most
# the stock can sustain, which a logistic stock gives at half stock and is growth x capacity / 4: so
# capacity per tile = 4 x a year's catch at half stock / (those tiles x growth).
const FISH_GROWTH_PER_YEAR: float = 0.6
const GAME_GROWTH_PER_YEAR: float = 0.35
const STOCK_INFLOW_PER_YEAR: float = 0.02
const FISH_STOCK_PER_WATER_TILE: float = 4.0 * FISHER_FOOD_PER_DAY * 360.0 * 0.5 / (FISHER_FULL_WATER_TILES * FISH_GROWTH_PER_YEAR)
const GAME_STOCK_PER_WOODS_TILE: float = 4.0 * HUNTER_FOOD_PER_DAY * 360.0 * 0.5 / (HUNTER_FULL_WOODS_TILES * GAME_GROWTH_PER_YEAR)
# Hazards. Some springs (HIGH_WATER_CHANCE) bring high water: a field beside a river or lake yields
# HIGH_WATER_FIELD_YIELD of its spring harvest. In winter, an unfenced hunter's lodge or gatherer's
# camp within WOLF_WOODS_DISTANCE of woods works warily: WOLF_WINTER_YIELD of its output.
const HIGH_WATER_CHANCE: float = 0.33
const HIGH_WATER_FIELD_YIELD: float = 0.4
const WOLF_WINTER_YIELD: float = 0.75
const WOLF_WOODS_DISTANCE: int = 2
# A herder's fold grazes its flock on open land within HERDER_REACH: HERDER_WOOL_PER_DAY when
# HERDER_FULL_PASTURE_TILES of pasture lie in reach (hill tiles count double: the hill pasture of
# the land table). Wolves threaten an unfenced fold at the woods' edge in winter, as they do a lodge.
const HERDER_WOOL_PER_DAY: float = 1.0
const HERDER_REACH: int = 3
const HERDER_FULL_PASTURE_TILES: int = 90
# A quarry stands on stone (TownDeposits, sprint S1b): it cuts its full rate with
# QUARRY_FULL_DEPOSIT_TILES of the best stone underfoot, less on fewer tiles or poorer stone. A
# deposit tile's grade runs from DEPOSIT_GRADE_FLOOR (a lone tile at an outcrop's edge) to 1 (stone
# all round it). Each tile holds STONE_DEPOSIT_UNITS_PER_TILE blocks: a quarry on four good tiles
# works for about three years at its full rate.
const QUARRY_FULL_DEPOSIT_TILES: int = 4
const DEPOSIT_GRADE_FLOOR: float = 0.4
const STONE_DEPOSIT_UNITS_PER_TILE: int = 600
# Clay (sprint S5) lies on open ground beside rivers and lakes, CLAY_DEPOSIT_UNITS_PER_TILE bricks'
# worth a tile; a brickworks stands on it as a quarry stands on stone. Some stone outcrops are
# limestone (LIMESTONE_SHARE of them, by place); a lime kiln must stand within
# LIME_KILN_LIMESTONE_REACH tiles of limestone.
const CLAY_DEPOSIT_UNITS_PER_TILE: int = 400
const LIMESTONE_SHARE: float = 0.45
const LIME_KILN_LIMESTONE_REACH: int = 4

# --- Clothing (docs/FIRST_STAGE_LOOP.md, milestone 6) ---
# A garment lasts CLOTHING_DAYS_PER_PERSON, so a town needs one for every that many people a day
# (at least one). Wool is spun and worn at home: it meets the clothing need as it is, except under
# the meta "ind1_cloth", where it must be spun and woven first (cloth, below).
const CLOTHING_DAYS_PER_PERSON: float = 90.0

# --- Industries wave 1: cloth (IND1a; Industries, docs/INDUSTRIES.md) ---
# Brief: docs/sprint/briefs/IND1_industries.md. Only under the metas "ind1_cloth" and "ind1_needs".
# A weaver's shed (spinning wheel and treadle loom) makes WEAVER_CLOTHING_PER_DAY garment units from
# WEAVER_WOOL_PER_CLOTHING wool each; its hand loom (spindle and warp-weighted loom) a third of that
# (TIER0_OUTPUT_FRACTION), with no tools. A garment unit is a quarter of a person's year of clothing:
# the hand loom's 3 family-days a unit is about 60 working hours, the order of the experimental
# archaeology (EXARC; KU Centre for Textile Research), and the tier ratio of 3 sits within the treadle
# loom's and wheel's commonly cited two to three times. Inputs are whole units; wool per garment is
# generous by game convention (one fold still clothes the town it clothes today).
const WEAVER_CLOTHING_PER_DAY: float = 1.0
const WEAVER_WOOL_PER_CLOTHING: int = 1
# Goods that must be worked before they meet a need, and what they become: under ind1_cloth raw
# wool clothes no one (City's need-bucket readers skip it). It still counts as the stuff of clothing
# where families judge what the town goes without (FamilyInitiative.get_unmet_need).
const WORKED_BEFORE_USE: Dictionary = {"wool": "clothing"}
# A trade that works an input (the weaver) weighs the input in its reach against its use over
# FamilyInitiative.SHORTAGE_HORIZON_DAYS: at most this much against when it would have none (judged).
const INPUT_SHORT_WEIGHT: float = 2.0
# Side work at home (HouseholdEconomy, activity "clothing"): winter is the time for spinning, and
# the harvest takes the time in autumn (judged, before any comparison).
const SPINNING_WINTER_WEIGHT: float = 1.0
const SPINNING_HARVEST_WEIGHT: float = 0.5

# --- Industries wave 1: pottery (IND1b; Industries, docs/INDUSTRIES.md) ---
# Brief: docs/sprint/briefs/IND1_industries.md. Only under the meta "ind1_pottery". A potter's kiln
# (a wheel and an updraft kiln) makes POTTER_POTTERY_PER_DAY pots, the workshop convention
# (EXPANDED_GOODS_PER_DAY), each from a unit of the clay underfoot (TownDeposits, shared with the
# brickworks) and POTTER_WOOD_PER_POT wood (as for a brick; inputs are whole units). Its firing pit
# (coiled pots fired in an open pit) makes a third of that (TIER0_OUTPUT_FRACTION), with no tools;
# wheel and kiln raise output several-fold over coiling and pit firing.
const POTTER_POTTERY_PER_DAY: float = 2.0
const POTTER_WOOD_PER_POT: int = 1
# Pots in the store are jars: each keeps JAR_FOOD_KEPT food, which spoils at JAR_SPOIL_FACTOR of the
# open rate. Food under storehouse roofs counts first (STOREHOUSE_SPOIL_FACTOR), jars cover what is
# left; they don't stack. 0.5 sits between open storage and the storehouse's 0.4 (judged, before any
# comparison): sealed jars keep damp and vermin out, a raised, roofed store does more. A jar in use
# breaks at JAR_BREAK_PER_YEAR, so lasts about four years (storage jars last years in use: Longacre
# 1985 and the Kalinga project; Shott).
const JAR_FOOD_KEPT: float = 15.0
const JAR_SPOIL_FACTOR: float = 0.5
const JAR_BREAK_PER_YEAR: float = 0.25

# --- Iron line (C3; IronLine, docs/TOOLS_LINE_BRIEF.md) ---
# C3a (meta "c3_iron"): iron is dug and smelted by one family on ore land with woods in reach, and the
# toolmaker works it. The bloomery stands on iron (TownDeposits, as a quarry on stone) and supplies
# itself: BLOOMERY_SELF_IRON_PER_DAY iron, each from ORE_PER_IRON units of the deposit underfoot and
# SELF_SMELT_WOOD_PER_IRON wood felled as a woodcutter fells (TownWoodland.take_timber), the charcoal
# for the smelt and the forge. No burning or smelting in winter (IRON_SELF_WINTER_FACTOR); its
# smelting hearth makes a third (TIER0_OUTPUT_FRACTION), with no tools. A deposit tile holds
# IRON_DEPOSIT_UNITS_PER_TILE. The units are game conventions (brief, Grounding): an experimental
# Wealden bloom was about a tenth of its ore's mass, charcoal about equal to the ore; 4 wood a
# charcoal, 3 charcoal an iron.
const BLOOMERY_SELF_IRON_PER_DAY: float = 0.25
const ORE_PER_IRON: int = 2
const SELF_SMELT_WOOD_PER_IRON: int = 12
const IRON_SELF_WINTER_FACTOR: float = 0.0
const IRON_DEPOSIT_UNITS_PER_TILE: int = 800
# A toolmaker that can draw iron works TOOLMAKER_IRON_PER_DAY of it (at its family's pace, as its wood
# tools) into TOOLS_PER_IRON tools each, iron first and wood with the rest of its day. One "tools" is
# one upkeep of wear, about 0.2 kg of iron edge re-steeled or replaced, so a 1 kg bar is five (the
# brief's per-capita check: 0.7 kg a person a year at 300 people, under England's 1.6 in 1500). It
# needs no hearth wood, so it works in winter from the iron in store.
const TOOLMAKER_IRON_PER_DAY: float = 1.0
const TOOLS_PER_IRON: int = 5
# A trader that offers iron carries TRADER_IRON_GRAIN of it (about ten bars) against the usual
# TRADER_GRAIN_PER_GOOD; offers are seeded per visit, so iron is on offer at about a third of them.
const TRADER_IRON_GRAIN: float = 300.0
# C3b (meta "c3_iron_line", needs "c3_iron"): the line splits. A mine (its ore pit by hand) digs
# ORE_PER_DAY of the iron deposit underfoot, times the deposit factor, as a quarry digs stone; four
# good tiles last about two years at full rate. A collier's hearth (its charcoal clamp by hand) stands
# in woods as a woodcutter does and burns CHARCOAL_PER_DAY, felling CHARCOAL_WOOD_PER_UNIT wood for
# each, none in winter (CHARCOAL_WINTER_FACTOR); charcoal isn't hearth fuel. A bloomery that can draw
# BLOOMERY_BOUGHT_INPUTS for a bar smelts BLOOMERY_IRON_PER_DAY all year from stock; short of either,
# it falls back to supplying itself (BLOOMERY_SELF_IRON_PER_DAY), as a workplace without tools falls to
# hand work. The toolmaker's bar takes TOOLMAKER_CHARCOAL_PER_IRON for the forge, except a bar the
# bloomery supplied itself, whose forge charcoal its 12 wood already paid (C3a folded the forge's fuel
# into that felling: 3 charcoal a bar, 2 for the smelt and 1 for the forge; IronLine's forge credit,
# so that charcoal can't be smelted as bought charcoal). Labour per
# upkeep on the split line (brief): ore 0.5, charcoal 2.0, bloom 0.67, smith 1, about 0.83 against
# the wood route's 1.33.
const BLOOMERY_IRON_PER_DAY: float = 1.5
const BLOOMERY_BOUGHT_INPUTS: Dictionary = {"ore": 2, "charcoal": 2}
const ORE_PER_DAY: float = 4.0
const CHARCOAL_PER_DAY: float = 2.0
const CHARCOAL_WOOD_PER_UNIT: int = 4
const CHARCOAL_WINTER_FACTOR: float = 0.0
const TOOLMAKER_CHARCOAL_PER_IRON: int = 1
# The line note (IronLine.note_wait): a stage that held up the next on this many days of a month shows
# on the Overview card, and names the stage a work petition asks for (the WinterOptions.note_wait
# pattern; brief, "How a broken stage shows").
const IRON_LINE_WAIT_DAYS: int = 10

# --- Ambitions (docs/FIRST_STAGE_LOOP.md, milestone 3; FamilyAmbitions) ---
# A fulfilled ambition adds FULFILLED_CONTENTMENT to a family's contentment (at most
# MAX_CONTENTMENT), which fades by one every CONTENTMENT_FADE_MONTHS. Each point of contentment
# raises the hardship a family endures before leaving by one. Every content family adds
# CONTENT_ATTRACTION to the town's monthly arrival chance, at most CONTENT_ATTRACTION_MAX in all.
# An ambition waiting longer than AMBITION_PATIENCE_MONTHS lowers the hardship a family endures by
# AMBITION_WAITING_STRAIN.
# A family wants its field fenced once FENCE_WISH_TRIPS trips a day cross it.
const MAX_CONTENTMENT: int = 4
const FULFILLED_CONTENTMENT: int = 2
const CONTENTMENT_FADE_MONTHS: int = 12
const AMBITION_PATIENCE_MONTHS: int = 12
const AMBITION_WAITING_STRAIN: int = 1
const FENCE_WISH_TRIPS: float = 0.5
const CONTENT_ATTRACTION: int = 3
const CONTENT_ATTRACTION_MAX: int = 15

# --- Home ladder (docs/archive/BUILDER_DIRECTION.md; HomeLadder) ---
# A home climbs a rung after LADDER_RISE_MONTHS months with every need of the next rung, and drops
# one after LADDER_FALL_MONTHS lacking a need of its own; LADDER_SLIPPING_MONTHS into slipping it
# endures LADDER_SLIPPING_STRAIN less hardship. Each rung adds LADDER_OUTPUT_BONUS to the family's
# work, LADDER_ENDURANCE_PER_RUNG to the hardship it endures, and LADDER_ATTRACTION_PER_RUNG to
# the town's monthly arrival chance (at most LADDER_ATTRACTION_MAX). A proper workplace counts as
# kept in tools at LADDER_KEPT_UP_LEVEL upkeep or better. A home uses one item of household goods
# every LADDER_GOODS_DAYS_PER_HOME days, and keeps clothing or goods it was given for
# LADDER_SOFT_GOODS_KEEP_DAYS. First values for the owner's playtest, not tuned.
const LADDER_RISE_MONTHS: int = 3
const LADDER_FALL_MONTHS: int = 3
const LADDER_SLIPPING_MONTHS: int = 2
const LADDER_SLIPPING_STRAIN: int = 1
const LADDER_OUTPUT_BONUS: Array[float] = [0.0, 0.1, 0.2]
const LADDER_ENDURANCE_PER_RUNG: int = 1
const LADDER_ATTRACTION_PER_RUNG: int = 2
const LADDER_ATTRACTION_MAX: int = 12
const LADDER_KEPT_UP_LEVEL: int = 75
const LADDER_GOODS_DAYS_PER_HOME: float = 30.0
# A home supplied with clothing or household goods has them this many days.
const LADDER_SOFT_GOODS_KEEP_DAYS: int = 30

# --- Coin (NationCoin, CoinMarket; docs/COINS_AND_NATIONS.md) ---
# Coins struck from one unit of metal: a copper penny's metal is worth 0.4 food, a steel crown's 2.25.
const COINS_PER_METAL: int = 20
# The worth, in food, of the coin a family keeps by it for each person, and of the community's chest at
# founding for each family.
const COIN_PURSE_PER_PERSON: float = 15.0
const COIN_CHEST_PER_FAMILY: float = 20.0
# Part of a month's intended buying a family wants in coin beside its usual purse.
const COIN_SPENDING_SHARE: float = 0.5
const COIN_DOWRY_SHARE: float = 0.25
# How far each point of a value moves a family's liking for coin, and the least it can like it.
const COIN_TASTE_PER_POINT: float = 0.1
const COIN_TASTE_MIN: float = 0.3
# How strongly a purse's fullness moves what a coin is worth to its family (the power its wanted coins
# over its purse is raised to), and the share of what it wants below which a purse counts as empty.
const COIN_PURSE_PULL: float = 0.25
const COIN_EMPTY_PURSE: float = 0.1
const COIN_HAGGLE_PER_POINT: float = 0.05
# Food to a seller with plenty, and a good its owner has no use for, against their price.
const COIN_UNWANTED_FOOD: float = 0.85
const COIN_SPARE_GOOD: float = 0.95
# The most a deal may cost a buyer over the goods' price, and for food when hungry.
const COIN_WORTH_LIMIT: float = 1.25
const COIN_HUNGRY_LIMIT: float = 2.0
const COIN_WANTS_FOOD_DAYS: int = 30
const COIN_HUNGRY_DAYS: int = 7
const COIN_INPUT_DAYS: int = 15
const COIN_MARKET_ROUNDS: int = 3
const COIN_STALLS_VISITED: int = 8
# How far a price that nothing stood behind goes back to the good's usual worth by the next market day (FamilyMarket.fade_prices).
const PRICE_FADES: float = 0.25

# --- Trade inside a nation (NationTrade, CommunityLevers; docs/COINS_AND_NATIONS.md) ---
# The nation's nearest towns a town deals with, and how far a loaded cart goes in a day.
const TRADE_TOWNS_KNOWN: int = 6
const TRADE_TILES_PER_DAY: float = 30.0
# Trust each month from sharing the common stores alike, by what each family holds right (TownSocial.
# judge_equal_share): it costs more with those against it than it wins with those for it.
const EQUAL_SHARE_WELCOMED: float = 0.1
const EQUAL_SHARE_RESENTED: float = 0.2
# Help from the common stores is held against a family for a year (TownSocial.FAIR_RELIEF); this many
# times within it is taken in good part when it was needed.
const GRANT_REMEMBERED_DAYS: int = 360
const RELIEF_BORNE: int = 2
# Days between traders on foot to a town with no road or river out.
const TRADE_PEDLAR_INTERVAL_DAYS: int = 60
# What a town of TRADE_USUAL_PEOPLE wants in stock of each good, in food's worth; it settles at more of
# what it makes and less of what it lacks, and drifts back by a share each month.
const TRADE_USUAL_PEOPLE: float = 2000.0
# From how many people a town sells what crafts make and wants food, and under how many it is the other way (TradeLands).
const TRADE_CITY_PEOPLE: int = 6000
const TRADE_VILLAGE_PEOPLE: int = 1200
const TRADE_TOWN_WORTH: float = 600.0
const TRADE_PLENTY_PERCENT: int = 30
const TRADE_SCARCE_PERCENT: int = 30
const TRADE_STOCK_BY_LEAN: Dictionary = {"plenty": 2.5, "usual": 1.0, "scarce": 0.35}
const TRADE_STOCK_DRIFT: float = 0.25
# The most of its stock a town parts with at once, and what it must gain on a deal.
const TRADE_STOCK_PART: float = 0.5
const TRADE_PARTNER_GAIN: float = 1.1
const TRADE_STEP_WORTH: float = 15.0
# Offers that come in: how many stand at once, the monthly chance of one, how long it stands, what it is
# for at most (food's worth, and the share of the community's holding), and how mean it can be.
const TRADE_OFFERS_STANDING: int = 3
const TRADE_OFFER_CHANCE: float = 0.6
const TRADE_OFFER_DAYS: int = 45
const TRADE_OFFER_WORTH: float = 90.0
# A town of this many people is asked for a cart's worth, a bigger one for more.
const TRADE_OFFER_CART_PEOPLE: float = 250.0
const TRADE_OFFER_MOST_CARTS: float = 12.0
# Food's worth a cart costs for each day on the road, there and back: less than that isn't sent for.
const TRADE_OFFER_ROAD_COST: float = 0.4
# The least part of what it asks for that a town offers in return, at the asked town's own prices.
const TRADE_OFFER_FAIREST: float = 0.6
const TRADE_OFFER_PART: float = 0.34
const TRADE_OFFER_COIN_CHANCE: float = 0.5
const TRADE_OFFER_MEANEST: float = 0.8
# Independent traders: kinds of goods each way, the price gap worth a journey, and the purse they carry.
const TRADE_TRADER_KINDS: int = 5
const TRADE_TRADER_MARGIN: float = 1.2
const TRADE_TRADER_PURSE: float = 150.0
const TRADE_LOTS_SHOWN: int = 8
# What the community may buy or levy at once of what families can spare; a levy's wait and its cost in trust.
const LEVY_SHARE: float = 0.25
const LEVY_WAIT_DAYS: int = 90
const LEVY_GRUDGE: float = 0.5
# The town's order (TownOrders). First guesses: docs/RESEARCH_QUESTIONS.md asks for the real ones.
const ORDER_AMOUNTS: Array[int] = [5, 10, 20, 40]
# The town's eating the community keeps back before it pays in food.
const ORDER_FOOD_LEFT_DAYS: int = 30
const ORDER_WEIGHT: float = 2.5
const ORDER_CALLS_FROM: float = 0.5
const ORDER_MONTHS_AHEAD: float = 2.0
# Trust lost: goods brought and not paid for; an order called off, by who only sold to it and who lives by it.
const ORDER_UNPAID: float = 0.25
const ORDER_BROKEN_SELLER: float = 0.5
const ORDER_BROKEN_MAKER: float = 1.5
# A way of a craft (CraftWays). First guesses, all of them. The level of the trade below which it is forgotten, what
# it adds to a day's make at most, and to a good's worth elsewhere for each family that holds it (up to so many);
# how many must hold it, and how long, before it is a tradition, and what that multiplies its worth by.
const WAY_KEPT_FROM: float = 0.2
const WAY_OUTPUT: float = 0.3
const WAY_WORTH: float = 0.08
const WAY_COMMON_HOLDERS: int = 3
const WAY_OLD_DAYS: int = 2880
const WAY_OLD_WORTH: float = 1.5
const WAY_DRAWS_FAMILIES: int = 5
const WAY_WORK_WEIGHT: float = 1.0
# A family that keeps a town for the player (TownSteward): how many are offered, the hands that make a trade the
# town's living, the letters kept, and what families feel: at the choice, and the keeper when it is dismissed.
const STEWARD_CANDIDATES: int = 3
const STEWARD_LIVING_FROM: int = 2
const STEWARD_LETTERS: int = 8
const STEWARD_WELCOME: float = 0.5
const STEWARD_DISMISSED: float = 1.0
# Families asking for another keeper, and who names one (KeeperClaims). First guesses. How far ahead of the keeper the
# other must be, as a part of all families and at least; how much better a family must think of one to ask, or the town
# of one to choose it over the one it has; the days the player has; what an answer does to trust, and to a founded
# town's bond.
const CLAIM_PREFERS: float = 1.0
const CLAIM_CHOICE_EDGE: float = 0.25
const CLAIM_LEAD: float = 0.34
const CLAIM_LEAST: int = 3
const CLAIM_WAITS: int = 45
const CLAIM_FELT: float = 0.5
const CLAIM_HEARD_BOND: float = 5.0
const CLAIM_REFUSED_BOND: float = 8.0
# The choice granted to the town, or the town to a house: at once, on the keeper's loyalty, on the bond each month (a
# house's hold pulls more each year, up to a most), and when it is taken back.
const GRANT_BOND: float = 10.0
const GRANT_HOUSE_TRUST: float = 1.0
const GRANT_TOWN_LOYALTY: float = 0.5
const GRANT_HOUSE_LOYALTY: float = 1.0
const GRANT_TOWN_FELT: float = 0.6
const GRANT_HOUSE_FELT: float = 0.1
const GRANT_HOUSE_MOST: float = 1.5
const GRANT_BROKEN_TRUST: float = 1.0
const GRANT_BROKEN_BOND: float = 20.0
# Founding a town from another (DaughterTown): the families that must stay behind, the fewest that can found one (the
# most is FOUNDING_FAMILIES), and how much leading one draws a family.
const DAUGHTER_KEEPS: int = 10
const DAUGHTER_LEAST: int = 4
const DAUGHTER_OFFICE: float = 1.0
# In a town with quarters, the part of their families ready to go.
const DAUGHTER_QUARTERS_PART: float = 0.02
# How far off settlers know the land, in regional tiles; past it, how many of them a day families cover with all they own.
const DAUGHTER_KNOWN_TILES: float = 100.0
const DAUGHTER_TILES_A_DAY: float = 10.0
# The settlers' chest (SettlersChest): days of food the community keeps before any is locked away, and the trust each
# hungry family loses a month while there is food in it.
const CHEST_FOOD_DAYS_KEPT: int = 45
const CHEST_RESENTED: float = 0.75
# A town's bond to the player's realm (Realm), 0 to 100: where it starts and drifts back to, below what it is uneasy,
# breaks with the player, or is devoted above; the months it refuses before it goes. Dues are a part of a month's food.
# The rest is what a month of each thing does to the bond. First guesses.
const REALM_BOND_START: float = 60.0
const REALM_UNEASY: float = 35.0
const REALM_BREAKS: float = 20.0
const REALM_DEVOTED: float = 80.0
const REALM_PATIENCE: int = 6
const REALM_DUES: Dictionary = {"none": 0.0, "light": 0.05, "heavy": 0.125}
const REALM_DUES_FELT: float = 25.0
const REALM_HELP_FELT: float = 15.0
const REALM_HELP_MOST: float = 3.0
const REALM_HUNGER_FELT: float = 5.0
const REALM_TRUST_FELT: float = 0.75
const REALM_KEEPER_FELT: float = 1.5
const REALM_OWN_RULE_FELT: float = 0.3
const REALM_STANDS_ALONE: int = 100
const REALM_SIZE_FELT: float = 0.5
const REALM_FADES: float = 0.03
# The towns a leader can look to in person (a governor and all under it count as one; RealmTies adds to it), and what
# each one past that does in a month to every town no governor looks to, up to a most.
const REALM_IN_PERSON: int = 8
const REALM_STRETCHED_FELT: float = 0.15
const REALM_STRETCHED_MOST: float = 2.4
# Governors (Governors): the towns one can be over; below which bond it spares a town dues and from which it presses it,
# when asked to take what each can bear; the part of the dues it keeps, when it goes its own way, and more when its house
# holds the land; what the post and its loss do to its trust, and its loss to its towns' bond at a full following.
const GOVERNOR_TOWNS: int = 6
const GOVERNOR_SPARES: float = 45.0
const GOVERNOR_PRESSES: float = 72.0
const GOVERNOR_CUT: float = 0.1
const GOVERNOR_CUT_OWN_WAY: float = 0.25
const GOVERNOR_CUT_HOUSE: float = 0.1
const GOVERNOR_HONOURED: float = 1.0
const GOVERNOR_RECALLED: float = 1.5
const GOVERNOR_RECALL_FELT: float = 15.0
# Its following, out of 100: for each year in the post, up to a most; if it named every keeper; for each point its towns'
# bond is from where bonds start; if everyone at home likes it; for each home of its name, up to a most.
const GOVERNOR_YEARS_FELT: float = 4.0
const GOVERNOR_YEARS_MOST: float = 32.0
const GOVERNOR_NAMED_FELT: float = 20.0
const GOVERNOR_BOND_FELT: float = 0.6
const GOVERNOR_LIKED_FELT: float = 15.0
const GOVERNOR_HOMES_FELT: float = 2.0
const GOVERNOR_HOMES_MOST: float = 12.0
# From what following one that isn't loyal asks for more; the days it waits for an answer, and until it would ask again;
# and the months between saying it will leave and leaving.
const GOVERNOR_ASKS_AT: float = 45.0
const GOVERNOR_ASK_DAYS: int = 60
const GOVERNOR_QUIET_DAYS: int = 720
const GOVERNOR_BREAKS_MONTHS: int = 5
# One town's fighters standing with another (RealmGuard): what it does to the bond and to trust in the town they came
# to, in one beaten while others could have come, and in one that loses a fighter so. The days its news is shown.
const GUARD_CAME_BOND: float = 8.0
const GUARD_CAME_TRUST: float = 0.25
const GUARD_ABANDONED_BOND: float = 10.0
const GUARD_LOST_BOND: float = 3.0
const GUARD_LOST_TRUST: float = 1.0
const GUARD_TALE_DAYS: int = 15
# A master brought in (TownMasters). First guesses: docs/RESEARCH_QUESTIONS.md, 6 and 7. The years it promises, how
# many times what it eats its keep is, the chance a month that one comes (percent) and what moves it, and how long
# the offer and the wait for a home last.
const MASTER_DAYS: int = 1080
const MASTER_PEOPLE: int = 3
const MASTER_KEEP: Dictionary = {"plain": 1, "generous": 2, "stopped": 0}
# Months of keep handed over when it comes; none sets out for a town that doesn't hold them.
const MASTER_LAID_BY_MONTHS: int = 6
const MASTER_CHANCE: float = 18.0
const MASTER_CHANCE_TEACH: Dictionary = {"own": 12.0, "pupil": 0.0, "open": -8.0}
const MASTER_CHANCE_GENEROUS: float = 12.0
const MASTER_CHANCE_ORDER: float = 10.0
const MASTER_CHANCE_TOWN: float = 0.3
const MASTER_CHANCE_MOST: int = 60
const MASTER_OFFER_DAYS: int = 360
const MASTER_HOME_DAYS: int = 180
const MASTER_VALUE_TRIES: int = 12
const MASTER_WORK_WEIGHT: float = 6.0
# Teaching: months to learn the way, one pupil or all comers; the days before it picks a pupil itself; how many
# families it is offered; what a pupil's own work loses; months between warmer ties; and its values' monthly pull.
const MASTER_TEACH_MONTHS: int = 18
const MASTER_TEACH_MONTHS_OPEN: int = 30
const MASTER_CHOOSES_DAYS: int = 90
const MASTER_CANDIDATES: int = 3
# Families not at the craft who come to learn at once, where it teaches all comers.
const MASTER_CLASS: int = 3
const MASTER_PUPIL_OUTPUT: float = 0.9
const MASTER_TIE_MONTHS: int = 6
const MASTER_EVIDENCE: float = 0.06
# Trust: those set below a master or passed over, the family chosen, a month's keep unpaid, a hungry family that
# sees it fed, and the town's word broken. Months unpaid before it leaves.
const MASTER_PASSED_OVER: float = 0.25
const MASTER_CHOSEN: float = 0.5
const MASTER_UNPAID_TRUST: float = 0.5
const MASTER_FED_FIRST: float = 0.25
const MASTER_BROKEN_WORD: float = 0.5
const MASTER_UNPAID_LEAVES: int = 2
# How long, and how much, other masters hold a broken word against the town.
const MASTER_BROKEN_DAYS: int = 1080
const MASTER_CHANCE_BROKEN: float = 20.0
# Months of its own food a pupil keeps back before it pays for its learning.
const MASTER_PUPIL_KEEPS_MONTHS: int = 2
# Staying: what the road is worth to it, a gift's months of keep and weight, and the days' notice the player gets.
const MASTER_ROAD: float = 1.5
const MASTER_GIFT_MONTHS: int = 3
const MASTER_GIFT_WEIGHT: float = 1.5
const MASTER_WARN_DAYS: int = 90
# Another town sends for a family that holds a way: the chance a month for each (up to WAY_COMMON_HOLDERS), the
# days it waits for an answer and between two such, and the trust it costs to forbid it.
const BID_CHANCE: float = 0.02
const BID_DAYS: int = 60
const BID_EVERY_DAYS: int = 540
const BID_FORBIDDEN: float = 1.0
# A call on the families' stores (CommonCall). What the common store should hold: days of the toolmakers'
# wood, and of the town's eating while families go hungry. When it is raised: units worth the trouble, the
# families it takes, the days before a good is raised again once answered or left, and how long its news shows.
const CALL_WOOD_DAYS: int = 60
const CALL_FOOD_DAYS: int = 15
const CALL_WORTH_ASKING: int = 15
const CALL_LEAST_FAMILIES: int = 5
const CALL_WAIT_DAYS: int = 45
const CALL_LEAVE_DAYS: int = 90
const CALL_NEWS_DAYS: int = 10
# Asked, the part of its spare goods a family gives: this, more for each step its ways and its trust lean
# toward giving, less for each time families were asked in the year.
const CALL_ASK_PART: float = 0.35
const CALL_ASK_LEAN: float = 0.1
const CALL_ASK_WEARS: float = 0.08
const CALL_ASK_LEAST: float = 0.1
const CALL_ASK_MOST: float = 0.8
const CALL_GIVER_STANDING: float = 0.5
const CALL_REFUSER_STANDING: float = 0.2
# Bought: the part of their spare goods families sell, over the market's price, from the community's food
# beyond the days it keeps, and the trust a fair price earns.
const CALL_BUY_PART: float = 0.6
const CALL_BUY_OVER: float = 1.1
const CALL_BUY_KEEPS_DAYS: int = 20
const CALL_BUY_TRUST: float = 0.1
# Levied: the part taken of what a family holds beyond half its own keep, and the part it hides: this
# much for one that neither trusts nor distrusts, more with distrust and with each levy in the year.
const CALL_LEVY_PART: float = 0.4
const CALL_HIDE: float = 0.12
const CALL_HIDE_MOST: float = 0.75
# The wagon train (WagonTrain): a wagon's load either way, the families for each wagon a town can send and
# the most it sends, the days there and back by the town's link, and how winter and mud slow it.
const WAGON_LOAD: int = 240
const WAGON_FAMILIES_EACH: int = 8
const WAGON_MOST: int = 6
const WAGON_DAYS: Dictionary = {"crossroads": 14, "road": 18, "river": 16, "": 30}
const WAGON_WINTER_SLOWS: float = 1.5
const WAGON_MIRED_DAYS: int = 6
const WAGON_REST_DAYS: int = 30
# What the market town pays of a good's worth, less as more of it is sold there in a year (half once this
# much worth has been), and what a bargainer adds for each step of its ways.
const WAGON_PRICE: float = 0.75
const WAGON_GLUT_WORTH: float = 5000.0
const WAGON_BARGAIN: float = 0.08
const WAGON_BARGAIN_MOST: float = 0.24
# What the community keeps back, in days; the least worth a journey; the part of that keep under which a
# good is lacking.
const WAGON_KEEPS_FOOD_DAYS: int = 60
const WAGON_KEEPS_WOOD_DAYS: int = 60
const WAGON_KEEPS_TOOLS_DAYS: int = 180
# Tools go only while the town makes what it wears out, or has this many months of them.
const WAGON_KEEPS_TOOLS_MONTHS: float = 36.0
const WAGON_LEAST_WORTH: float = 120.0
const WAGON_LACKS_BELOW: float = 0.4
# The road: how often robbers stop one wagon, more where there is no road, and what they take; how often a
# leader that keeps what it can does, and how much; how often one that distrusts the leaders never returns;
# a lucky market's gain; the wagon families' due, and the trust and standing a journey earns.
const WAGON_DANGER: float = 0.12
const WAGON_WILD_ROAD: float = 1.6
const WAGON_ROBBED: float = 0.4
const WAGON_SKIMS: float = 0.5
const WAGON_SKIMMED: float = 0.2
const WAGON_VANISHES: float = 0.35
const WAGON_LUCK: float = 1.25
const WAGON_DUE: float = 0.1
const WAGON_TRUST: float = 0.25
const WAGON_STANDING: float = 0.5
# The town's woods (CommonWoods). Coppiced: the pace of the work, the timber a stool puts on in a year, the
# least worth cutting and the most it grows to. A cutter's year (about 1,200 wood) then needs some 40 tiles.
const COPPICE_PACE: float = 0.9
const COPPICE_GROWTH_PER_YEAR: int = 30
const COPPICE_READY: int = 60
const COPPICE_FULL: int = 90
# Planting: the days each family gives in spring, and the tiles it plants.
const PLANTING_DAYS: int = 6
const PLANTED_PER_FAMILY: int = 3
const PLANTING_CLEAR_TILES: int = 2
# Keeping the rule: how far a family with no leaning either way keeps it, what letting a breaker pass takes
# off every family's keeping of it (and a fine gives back) and the most of that, how often breakers are
# looked for, the days a talk and a fine hold, the fine in food and what it costs in trust.
const WOODS_HEED: float = 0.5
const WOODS_SLACK_STEP: float = 0.5
const WOODS_SLACK_MOST: float = 3.0
const WOODS_WATCH_DAYS: int = 90
const WOODS_TALK_DAYS: int = 180
const WOODS_FINE_DAYS: int = 360
const WOODS_FINE: int = 40
const WOODS_FINE_GRUDGE: float = 0.75
# The woods are raised when they would last under this many years; put off, not again for these days.
const WOODS_WARN_YEARS: float = 5.0
const WOODS_QUIET_DAYS: int = 360
# A nation's policies (NationPolicy): the metal left in a light coin, the coin its towns hold against what
# they want by how much is struck, how much longer between traders when they need licences, what towns pay
# over the usual for a good the nation seeks, and the notice given before a change.
const NATION_LIGHT_COIN: float = 0.75
const NATION_MINT_STOCK: Dictionary = {"scarce": 0.6, "steady": 1.0, "plentiful": 1.6}
const NATION_LICENCE_WAIT: float = 1.75
const NATION_SOUGHT_PRICE: float = 1.4
const NATION_NOTICE_DAYS: int = 30
# Other nations' coins (ForeignCoin): how many neighbours a town knows; the part of a family's usual purse
# it wants of each one's coin, how much more within so many days of dealing with that nation; the coins
# counted as within reach against what is wanted; how well a coin is thought of by how much is struck and
# by its nation's year; the part of a town's want of coin that goes to a foreign one, and how much of it
# towns settle at; and the crown's part of an exchange under the "changed" law.
const FOREIGN_NATIONS_KNOWN: int = 3
const FOREIGN_PURSE_SHARE: float = 0.1
const FOREIGN_TRADE_PULL: float = 2.0
const FOREIGN_TRADE_DAYS: int = 360
const FOREIGN_WITHIN_REACH: float = 0.25
const FOREIGN_TRUST_BY_MINT: Dictionary = {"scarce": 1.2, "steady": 1.0, "plentiful": 0.85}
const FOREIGN_DEMAND_BY_EVENT: Dictionary = {"peace": 1.0, "war": 0.7, "poor_harvest": 0.8, "good_years": 1.3}
const FOREIGN_TOWN_SHARE: float = 0.3
const FOREIGN_TOWN_FILL: Array[float] = [0.7, 1.0, 1.4]
const FOREIGN_CHANGE_FEE: float = 0.1
# A foreign trader's purse: the part of it in this nation's coin, and what it gives up changing money.
const FOREIGN_TRADER_LOCAL_PART: float = 0.4
const FOREIGN_TRADER_CHANGE: float = 0.93
const FOREIGN_LOTS_SHOWN: int = 12

# --- Trade (docs/FIRST_STAGE_LOOP.md, The Way To Trade; TownTrade) ---
# What goods are worth in grain at the neutral town. A trader wants TRADER_WANT_KINDS goods from
# TRADER_WANTS and offers TRADER_OFFER_KINDS from TRADER_OFFERS, about TRADER_GRAIN_PER_GOOD grain
# of each. It pays TRADER_BID_SHARE of a good's value and asks TRADER_ASK_SHARE, and each unit it
# takes or sells moves its price by up to TRADER_PRICE_SLOPE of that over the visit. Lots are worth
# about TRADER_LOT_GRAIN. Traders come in summer and autumn every TRADER_INTERVAL_DAYS by the
# town's link (plus up to TRADER_INTERVAL_JITTER_DAYS) and stay TRADER_STAY_DAYS.
const VALUE_IN_GRAIN: Dictionary = {
	"food": 1.0,
	"wool": 3.0,
	"wood": 1.5,
	"tools": 10.0,
	"stone_blocks": 3.0,
	"bricks": 4.0,
	"cut_stone": 5.0,
	"carved_goods": 8.0,
	# C3a (IronLine): bar iron, worth five tools in upkeep less the smith's work. Only ever held under
	# the meta "c3_iron", so the stores' temptation elsewhere is unchanged.
	"iron": 30.0,
	# C3b (IronLine): a basket of ore, about a wood's worth of work, and a charcoal, which four wood go into.
	"ore": 4.0,
	"charcoal": 7.0,
}
const TRADER_WANTS: Array[String] = ["food", "wood", "tools", "stone_blocks", "bricks", "carved_goods"]
const TRADER_OFFERS: Array[String] = ["food", "wood", "tools", "stone_blocks", "wool"]
const TRADER_WANT_KINDS: int = 3
const TRADER_OFFER_KINDS: int = 2
const TRADER_GRAIN_PER_GOOD: float = 80.0
const TRADER_LOT_GRAIN: float = 15.0
const TRADER_BID_SHARE: float = 0.85
const TRADER_ASK_SHARE: float = 1.15
const TRADER_PRICE_SLOPE: float = 0.5
const TRADER_STAY_DAYS: int = 10
const TRADER_INTERVAL_DAYS: Dictionary = {"crossroads": 20, "road": 30, "river": 45}
const TRADER_INTERVAL_JITTER_DAYS: int = 6

# --- The founding compact (sprint S7; TownCompact) ---
# The share of a holding's work each preset gives the community, in every category. A workshop's
# output is divided by worth in grain: its inputs' worth goes back to whoever owned them, and only
# the worth the work added is shared at the rate, so nothing is claimed twice along a chain.
# WORKED_VALUE_IN_GRAIN prices the goods the trader never deals in, for that division only (adding
# them to VALUE_IN_GRAIN would change the stores' temptation to bandits).
const COMPACT_PRESETS: Dictionary = {"communal": 1.0, "shared": 0.6, "private": 0.2}
const COMPACT_RATE_STEP: float = 0.1
# A town founded through the founding window starts here; the player changes it in town (owner,
# 2026-11-19: the compact is no longer chosen at founding).
const DEFAULT_COMPACT_PRESET: String = "shared"
# --- Taxing and giving back (TownRelease; owner, 2026-11-19) ---
# The player's release of the community's goods moves in RELEASE_STEP. A family whose pride or
# grasp (weighted value strengths, TownRelease) reaches DRAW_STANCE_THRESHOLD draws as proud or as a
# hoarder. A proud family that takes from the community is humbled for HUMBLED_MONTHS: it endures
# HUMBLED_DEPARTURE_STRAIN less before leaving.
const RELEASE_STEP: float = 0.1
const DRAW_STANCE_THRESHOLD: float = 2.0
const HUMBLED_MONTHS: int = 3
const HUMBLED_DEPARTURE_STRAIN: int = 1
const WORKED_VALUE_IN_GRAIN: Dictionary = {
	"lime": 6.0,
	"mortar": 10.0,
	"masonry": 18.0,
	"statues": 25.0,
	"tiles": 7.0,
	"paving_stones": 4.0,
	# IND1a: wool 3 plus the spinning and weaving.
	"clothing": 5.0,
	# IND1b: the firing's wood 1.5 plus the work.
	"pottery": 3.0,
}
# Giving more than the compact asks (monthly): a family whose values and trust lean toward the
# community gives GIVE_SHARE_PER_POINT of what it holds beyond its own needs per point of lean, at
# most GIVE_SHARE_MAX. Its needs: GIVE_KEEPS_FOOD_DAYS of food, GIVE_KEEPS_FUEL_DAYS of winter fuel,
# and whatever its own building projects still wait for. Trust counts TRUST_GIVING_WEIGHT a step.
const GIVE_SHARE_PER_POINT: float = 0.05
const GIVE_SHARE_MAX: float = 0.3
const GIVE_KEEPS_FOOD_DAYS: int = 90
const GIVE_KEEPS_FUEL_DAYS: int = 90
const TRUST_GIVING_WEIGHT: float = 0.5

# --- The commons' rules (sprint S8; TownCommons) ---
# The days of the town's food the common table may keep back from families not in danger, as the
# player chooses them. Monthly grants pass GRANT_SHARE of the community's food and wood beyond the
# reserve and GRANT_KEEPS_DAYS of the town's need into families' own goods. A family asked for help
# on a hungry day gives only from what it holds beyond HELP_KEEPS_FOOD_DAYS of its own eating.
const COMMONS_RESERVE_STEPS: Array[int] = [0, 30, 60, 90]
const GRANT_SHARE: float = 0.25
const GRANT_KEEPS_DAYS: int = 60
const HELP_KEEPS_FOOD_DAYS: int = 30
# A family short on this many days in a month is in danger (the reserve feeds it) before the month's
# hardship falls at HouseholdMigration.HARDSHIP_SHORTAGE_DAYS: survival first. Found by the S8 smoke
# run: reading danger only from hardship and severe months, families left without ever counting
# as in danger while the reserve held food.
const DANGER_SHORT_DAYS: int = 5
# Relief work (TownCommons.offers_relief; docs/PLAYER_AUTHORITY_INVESTIGATION.md, E4): food the commons
# pays a family in need for each day it gives its spare time to a communal site. About what that
# fifth of a working day would make on a farm (judged 2026-11-08, before any comparison), and half
# what a family of four eats in a day. Its pull on the family's choice to help.
const RELIEF_FOOD_PER_DAY: int = 1
const RELIEF_WEIGHT: float = 2.0

# --- The market day (sprint S9; TownMarket) ---
# Monthly, families barter what they hold beyond their own needs, food the medium. A family keeps
# MARKET_KEEPS_FOOD_DAYS of its eating, wants food up to MARKET_WANTS_FOOD_DAYS and winter fuel for
# MARKET_WANTS_FUEL_DAYS, and wants twice a holding's upkeep in tools when it keeps the holding up.
# A good's price in food is its worth scaled by the town's demand against supply, between
# MARKET_PRICE_MIN and MARKET_PRICE_MAX. Insular families bring INSULAR_MARKET_SHARE less to market a
# point of strength (at least MARKET_SHARE_MIN of it); Hagglers take HAGGLE_PER_POINT more of what
# buyers pay a point. A family is prosperous on wealth PROSPEROUS_WEALTH_SHARE above the town's median.
const MARKET_KEEPS_FOOD_DAYS: int = 60
const MARKET_WANTS_FOOD_DAYS: int = 60
const MARKET_WANTS_FUEL_DAYS: int = 90
const MARKET_PRICE_MIN: float = 0.5
const MARKET_PRICE_MAX: float = 2.0
const INSULAR_MARKET_SHARE: float = 0.25
const MARKET_SHARE_MIN: float = 0.25
const HAGGLE_PER_POINT: float = 0.1
# family_market (FamilyMarket, M2): what a family weighing a trade counts for each doubling of its goods'
# market price over their worth, and as much against for each halving.
const MARKET_PRICE_WEIGHT: float = 2.0
# A live price has a family look at its work again (FamilyMarket.gets_price_news, meta "market_review"):
# another good at PRICE_REVIEW_HIGH times its worth. One doubling, the
# step MARKET_PRICE_WEIGHT weighs and CHANGE_MARGIN asks. A price counts for PRICE_LIVE_DAYS (three
# market days, the season a family reviews on) after paying demand last set it.
const PRICE_REVIEW_HIGH: float = 2.0
const PRICE_LIVE_DAYS: int = 90
const PROSPEROUS_WEALTH_SHARE: float = 2.0

# --- How far ahead a family plans (FamilyWood; owner 2026-12-03) ---
# A family plans over 1, 3, 6 or 12 months, by its values (FamilyWood.get_horizon_months). Each strength
# point of a value in WOOD_HORIZON_LONG pulls the horizon longer, each point of one in WOOD_HORIZON_SHORT
# pulls it shorter; the net picks the step, so a family with neither plans a season.
const WOOD_HORIZON_MONTHS: Array[int] = [1, 3, 6, 12]
const WOOD_HORIZON_NEUTRAL_STEP: int = 1
const WOOD_HORIZON_LONG: Dictionary = {
	"thrifty": "it puts by for the long run",
	"cautious": "it plans for the worst",
	"fatalistic": "it expects hard times",
	"rooted": "it means to be here for years",
}
const WOOD_HORIZON_SHORT: Dictionary = {
	"lavish": "it spends what it has",
	"daring": "it trusts the next season to provide",
	"hopeful": "it expects things to turn out",
	"wanderlust": "it may not stay",
}
# The market's price has no floor or ceiling (owner, 2026-12-03). This is not a floor: it is the least price
# the market will write, so a buyer's food budget never divides by zero.
const WOOD_PRICE_EPSILON: float = 0.01

# --- Goods reach the work that needs them (TOOLS2, behind metas, the first on by default: SprintDefaults; docs/sprint/briefs/TOOLS1_tool_collapse.md) ---
# "upkeep_tools_reach": while the community's tools are below the protected reserve, a family keeps
# and wants this many upkeeps of tools for its holding, as a family keeping its own holding up does.
const UPKEEP_REACH_UPKEEPS: int = 2
# "workshop_inputs_at_market": a working workshop's family keeps and wants this many days of its
# inputs at its base pace, about a month: one market day to the next (TOOLS1's wood probe).
const WORKSHOP_INPUT_MARKET_DAYS: int = 30

# --- A tool reserve for upkeep (TOOLR, behind the city meta "tool_reserve"; docs/sprint/briefs/TOOLR_tool_reserve.md) ---
# Carvers and sculptors use only the community's tools beyond this many days of the upkeep every kept-up
# workplace draws (City.get_tool_reserve), as workshops leave FUEL_RESERVE_DAYS of the hearths' wood. A
# season: through the winter the toolmakers stand idle for wood (the hearths' reserve takes the
# community's wood) while upkeep goes on, so the year's spare tools must carry it (TOOLR's trace, open
# owner decision 3 in docs/archive/BUILDER_DIRECTION.md).
const TOOL_RESERVE_DAYS: float = 90.0

# --- The community buys wood (WOOD1, behind the city meta "community_buys_wood"; TownMarket.community_buys_wood) ---
# On market day the community buys from families' spare wood the hearths' reserve plus this many days of
# the hearths it warms and of its working toolmakers' wood: a month, one market day to the next, as
# WORKSHOP_INPUT_MARKET_DAYS (WOOD1's trace: families hold 1-5% of the food a market buyer must keep).
const COMMUNITY_WOOD_DAYS: int = 30

# --- Winter wood (FUEL1, behind city metas; docs/sprint/briefs/BOOM1_boom_bust.md, fixes 1, 3, 4) ---
# "fuel_reserve_ahead" (TownFuel.get_reserve_ahead): from autumn the hearths' reserve that workshops
# leave in store is the coming winter's expected shortfall, at most this many days of the hearths'
# winter need: one cold season, the 90 days a family keeps for its own hearth (GIVE_KEEPS_FUEL_DAYS,
# MARKET_WANTS_FUEL_DAYS). "hearths_warm_in_part" adds no numbers.
const FUEL_RESERVE_AHEAD_CAP_DAYS: float = 90.0

# --- Winter options (WIN1, WinterOptions; docs/sprint/briefs/WIN1_winter_options.md) ---
# A cold month: this many short hearth days (City.fuel_short_days) in the month opens the options a cold
# winter answers (TM3's boom logs: the 20-day "cold_hearths" limit fired late, the 10-day signal earlier).
const WINTER_COLD_MONTH_DAYS: int = 10
# The community keeps a season of the hearths it warms before it sells or trades wood (SELL's signal and
# keep), and a donation gives a family a month of its hearth's wood.
const WINTER_SPARE_SEASON_DAYS: int = 90
const WINTER_GIFT_DAYS: int = 30
# Barter: a month of a workshop's inputs is what the community's use of a good counts (as
# WORKSHOP_INPUT_MARKET_DAYS counts a family's).
const WINTER_BARTER_USE_DAYS: int = 30

# --- The food limit's real causes (FOOD2, behind metas, these two on by default: SprintDefaults; docs/sprint/briefs/FOOD1_food_limit.md) ---
# "arrivals_read_hunger": the production gate on newcomers counts the newcomer's working hands as well
# as its mouths (the working adults an arriving family brings, as HouseholdMigration.resolve_arrival
# sets them, each making the town's food work per working adult), and passes anyway while all the
# food the town holds (the store with families' shares, and larders) covers the town's own daily
# shortfall plus the newcomer's eating for ARRIVAL_STORES_COVER_DAYS: a game convention, about its
# first harvest (FOOD1, fix 2b).
const ARRIVAL_WORKING_ADULTS: int = 2
const ARRIVAL_STORES_COVER_DAYS: int = 120
# "land_failing_review": a family on woods, water or pasture work whose land yields this share of the
# best it has yielded, or less, for a season (OccupationReview.STRAIN_MONTHS) looks at its work again:
# the failing-livelihood card's 0.67 (FOOD1, fix 3).
const LAND_FAILING_SHARE: float = 0.67

# --- Working to need (HouseholdEffort; owner, 2026-11-19: docs/WORK_TO_NEED.md) ---
# Under a compact, each family's output follows its effort: dedicated, eager, satisfied, lazy.
# It wants EFFORT_ENOUGH_DAYS of food and winter fuel (EFFORT_ENOUGH_PER_THRIFT more a point of
# thrifty, less a point of lavish, never under EFFORT_ENOUGH_MIN_DAYS), plus its own sites' materials
# and tools for its holding. A shortfall weighs EFFORT_NEED_WEIGHT at nothing met; holding twice its
# need weighs -EFFORT_PLENTY_WEIGHT. A score at or above each EFFORT_STAGE_SCORES entry reaches that
# stage (dedicated, eager, satisfied), below the last is lazy; a month moves one stage at most.
# Under EFFORT_SURVIVAL_DAYS of its own food, a family works as hard as it can.
const EFFORT_OUTPUT: Array[float] = [1.0, 0.85, 0.7, 0.55]
const EFFORT_ENOUGH_DAYS: float = 90.0
const EFFORT_ENOUGH_PER_THRIFT: float = 30.0
const EFFORT_ENOUGH_MIN_DAYS: float = 30.0
const EFFORT_NEED_WEIGHT: float = 8.0
const EFFORT_PLENTY_WEIGHT: float = 2.0
const EFFORT_STAGE_SCORES: Array[float] = [1.5, 0.5, -0.5]
const EFFORT_SURVIVAL_DAYS: float = 30.0
# Prepare for Hard Times asks a family to work on until it holds this much of its need.
const EFFORT_PREPARED_PLENTY: float = 1.5

# --- Petitions and councils (TownPetitions; owner, 2026-11-21: docs/FAMILIES_LEAD_PLAY.md) ---
# Where families lead, a family brings the player a petition: relief, home land, backing for work
# the town lacks, or a newcomer asking to stay. A new one opens at most every PETITION_MIN_GAP_DAYS,
# with at most PETITION_MAX_OPEN open; one left unanswered PETITION_EXPIRY_DAYS lapses and the family
# goes on as it would have. Relief gives RELIEF_PETITION_DAYS of the family's food from the
# community's. Backing lasts BACKED_DAYS; a trade is petitioned for once the town would run short of
# it by WORK_PETITION_SHORTAGE (FamilyInitiative.get_shortage). A council opens at each season's
# start and stands COUNCIL_DAYS.
const PETITION_MIN_GAP_DAYS: int = 40
const PETITION_MAX_OPEN: int = 2
const PETITION_EXPIRY_DAYS: int = 30
# What a "no" costs in the asking family's trust, and a refusal of food in want. Silence costs the same
# (TownPetitions.SILENCE), at most once in SILENCE_REST_DAYS from one family; its card says so louder in
# the last SILENCE_LOUD_DAYS.
const PETITION_NO_TRUST: float = 0.25
const RELIEF_NO_TRUST: float = 0.5
const SILENCE_REST_DAYS: int = 90
const SILENCE_LOUD_DAYS: int = 5
const RELIEF_PETITION_DAYS: float = 20.0
const BACKED_DAYS: int = 120
const WORK_PETITION_SHORTAGE: float = 0.3
const COUNCIL_DAYS: int = 10
# FL2 (owner decision 10): at most this many non-urgent petitions (work, land, calling, settler) are
# brought to a council together, the season's spike of decisions ("two to four" with the council).
const PETITION_COUNCIL_MAX: int = 3

# --- Policies (TownPolicies, POL1a; docs/sprint/briefs/POL1_standing_policies.md) ---
# A standing policy answers one kind of petition while its condition holds: days of food (the
# store's, counting everyone, for newcomers and settlers' homes; the community's after giving, for
# relief). Its days are set in POLICY_DAY_STEPS, a game convention around the wise stand-in's
# measured rules (30 and 45 days; tests/sim/divergence_check.gd, choose_wisely), and a new rule
# starts at POLICY_DEFAULT_DAYS. POLICY_REVIEW_DAYS after each answer by rule the outcome is watched
# for a misfire; at most POLICY_REVIEWS_MAX rules come up for review at one council. The log keeps
# POLICY_LOG_DAYS (two seasons), at most POLICY_LOG_MAX entries. A rule's answers show as a notice
# for POLICY_NOTICE_DAYS, the latest POLICY_NOTICES_SHOWN of them.
const POLICY_DAY_STEPS: Array[int] = [0, 15, 30, 45, 60, 90]
const POLICY_DEFAULT_DAYS: Dictionary = {"newcomer": 30, "settler": 45, "relief": 30, "calling": 30}
const POLICY_REVIEW_DAYS: int = 60
const POLICY_REVIEWS_MAX: int = 2
const POLICY_LOG_DAYS: int = 180
const POLICY_LOG_MAX: int = 60
const POLICY_NOTICE_DAYS: int = 10
const POLICY_NOTICES_SHOWN: int = 3
# Village by-laws (POL1b). A rule may test up to three of its kind's readings (POLICY_READINGS,
# the first the one a Hamlet rule tests; each the number its card shows, TownPetitions.get_reading),
# each set in its steps (POLICY_READING_STEPS) and added at POLICY_READING_DEFAULTS:
# - days: food days (the store's, or the community's after giving for relief) at least this;
# - leaving: no more than this many families thinking of leaving;
# - work: the newcomer has taken up work here (1: required);
# - grants: the family has had relief no more than this many times before;
# - shortage: the town would run short by at least this percent of its use (FamilyInitiative.get_shortage);
# - essential: the backer's own work isn't food, wood or tools (1: required);
# - after: a food producer leaving for its calling still leaves the town making this percent of what
#   it eats (the wise stand-in's 110);
# - covered: a maker of anything else leaving, the good still covers the season (1: required);
# - tools (TOOLW, with `tools_outlook`; the newcomer and settler rules, a fourth for the newcomer):
#   the tools in store hold at least this many months at today's size (ToolOutlook; a town that keeps up passes).
# A newcomer quota welcomes at most N a year by rule (POLICY_QUOTA_STEPS; 0 closes the town, as the
# Settlement Act's removal did); relief's budget gives at most B days of the town's eating a season
# (POLICY_BUDGET_STEPS), the Poor Relief Act's yearly rate made seasonal. Both are game conventions
# in steps around the wise stand-in's measured rules, not calibrated.
const POLICY_READINGS: Dictionary = {
	"newcomer": ["days", "leaving", "work"],
	"settler": ["days", "leaving"],
	"relief": ["days", "grants"],
	"work": ["shortage", "essential"],
	"calling": ["days", "after", "covered"],
}
const POLICY_READING_STEPS: Dictionary = {
	"days": [0, 15, 30, 45, 60, 90],
	"leaving": [0, 1, 2, 3],
	"work": [1],
	"grants": [0, 1, 2, 3],
	"shortage": [30, 50, 70, 90],
	"essential": [1],
	"after": [90, 100, 110, 125, 150],
	"covered": [1],
	"tools": TOOL_OUTLOOK_READING_STEPS,
	"deficit": TOOL_DEFICIT_READING_STEPS,
}
const POLICY_READING_DEFAULTS: Dictionary = {"leaving": 0, "work": 1, "grants": 1, "shortage": 30, "essential": 1, "after": 110, "covered": 1, "days": 30, "tools": TOOL_OUTLOOK_READING_DEFAULT, "deficit": TOOL_DEFICIT_READING_DEFAULT}
const POLICY_QUOTA_STEPS: Array[int] = [0, 1, 2, 3, 4, 6, 8]
const POLICY_DEFAULT_QUOTA: int = 3
const POLICY_BUDGET_STEPS: Array[int] = [2, 5, 10, 15, 20, 30]
const POLICY_DEFAULT_BUDGET: int = 10
# The Village tier's new-problem signals (read monthly, once the town is a Village): a family whose
# water takes at least POLICY_SIGNAL_WATER_SHARE of its day (half of WATER_TIME_CAP; URB1a, under
# urb1_water), a weaver with no wool in store (IND1a, under ind1_cloth), and the stand-ins that exist
# without either: a workplace whose carrying and walking take POLICY_SIGNAL_TRAVEL_SHARE of its day
# (TownLogistics.get_travel_share), or a workplace waiting for its successor after its family ended.
const POLICY_SIGNAL_WATER_SHARE: float = 0.125
const POLICY_SIGNAL_TRAVEL_SHARE: float = 0.25

# --- Commissioning commons (C2, TownCommissions; docs/COMMISSIONING_BRIEF.md) ---
# The player names a common work and an area; a family sites it there and builders raise it through
# TownConstruction. Costs and work days are the existing ones (BUILD_COSTS, BUILD_WORK_DAYS). These are
# conventions chosen before any run (the brief's Grounding), not tuned to a result.
# The named areas, in tiles (straight line, tile to tile): among the homes (of a home or residential
# land), at the heart (of the stockpile), by the water (of fresh water), and the ring out toward the
# edge (from the stockpile).
const COMMISSION_HOMES_RADIUS: float = 4.0
const COMMISSION_HEART_RADIUS: float = 8.0
const COMMISSION_WATER_RADIUS: float = 3.0
const COMMISSION_EDGE_NEAR: float = 8.0
const COMMISSION_EDGE_FAR: float = 16.0
# Siting, as HomeSites: every clear site in the area ranked by its distance terms, the best
# COMMISSION_ROUGH_KEEP weighed in full, and down that ranking at most COMMISSION_SHORTLIST checked for
# a route builders can carry along.
const COMMISSION_ROUGH_KEEP: int = 64
const COMMISSION_SHORTLIST: int = 8
# At most this many commissions open (waiting to be sited, or being built) at once.
const COMMISSIONS_OPEN_MAX: int = 2
# A commission with no clear ground in its area looks again this often (days), from stored state.
const COMMISSION_RETRY_DAYS: int = 5
# The siting family's standing when the work is finished (the step contest_land gives a family that
# yields land: TownSocial).
const COMMISSION_SITER_STANDING: float = 0.5
# A finished commission's card stays among the Overview's notices this many days; closed commissions
# beyond the newest COMMISSIONS_KEPT_CLOSED are dropped from City.commissions.
const COMMISSION_NOTICE_DAYS: int = 30
const COMMISSIONS_KEPT_CLOSED: int = 6
# A storehouse's site, in tiles of walking a day: the carrying it saves the workplaces whose loads
# would come to it rather than the store they use now (each load there and back, CARRY_LOAD units a
# load: TownLogistics.get_daily_units), the homes within reach of it (each worth this many tiles, up
# to the cap), farmland it would take, and a road at its door (HomeSites' road term).
const STOREHOUSE_SITE_HAUL_WEIGHT: float = 1.0
const STOREHOUSE_SITE_HOME_REACH: float = 6.0
const STOREHOUSE_SITE_HOME_WEIGHT: float = 0.5
const STOREHOUSE_SITE_HOMES_MAX: int = 12
const STOREHOUSE_SITE_FERTILE_WEIGHT: float = 1.5
const STOREHOUSE_SITE_ROAD_WEIGHT: float = 1.0
# C2b. The petition's area, near the asking family: within this many tiles of its home.
const COMMISSION_NEAR_RADIUS: float = 6.0
# A well's site, in tiles of walking a day: the walk it saves the families who would fetch from it
# rather than the water they use now (TownWater: each one's round trips a day, there and back, over
# what is nearer here than its nearest water now), counted for the first WELL_PEOPLE people only
# (beyond them the well queues). A family with no water it can reach counts as walking
# WELL_SITE_DRY_WALK tiles now. A hill doubles the dig (WELL_HILL_WORK_FACTOR): weighed as
# WELL_SITE_HILL_WEIGHT tiles a day. Beside a lane (a worn path or a road) the well is on the way;
# on a worn path it blocks it: WELL_SITE_LANE_WEIGHT either way.
const WELL_SITE_WALK_WEIGHT: float = 1.0
const WELL_SITE_DRY_WALK: float = 32.0
const WELL_SITE_HILL_WEIGHT: float = 4.0
const WELL_SITE_LANE_WEIGHT: float = 1.0
# A watch post's site: each tile out from the stockpile (up to COMMISSION_EDGE_FAR) worth
# WATCH_SITE_DISTANCE_WEIGHT; each home within WATCH_SITE_SIGHT tiles worth WATCH_SITE_HOME_WEIGHT (up
# to WATCH_SITE_HOMES_MAX); each wooded tile within WATCH_SITE_OPEN_RADIUS blocks the view, costing
# WATCH_SITE_WOODED_WEIGHT.
const WATCH_SITE_DISTANCE_WEIGHT: float = 0.5
const WATCH_SITE_SIGHT: float = 10.0
const WATCH_SITE_HOME_WEIGHT: float = 0.5
const WATCH_SITE_HOMES_MAX: int = 12
const WATCH_SITE_OPEN_RADIUS: int = 2
const WATCH_SITE_WOODED_WEIGHT: float = 0.25
# A meeting hall's site: the mean walk from the homes (HALL_SITE_HOME_WEIGHT a tile), the walk from
# the stockpile (HALL_SITE_HEART_WEIGHT a tile), farmland it would take, and a road at its door.
const HALL_SITE_HOME_WEIGHT: float = 1.0
const HALL_SITE_HEART_WEIGHT: float = 0.5
const HALL_SITE_FERTILE_WEIGHT: float = 1.5
const HALL_SITE_ROAD_WEIGHT: float = 1.0
# A finished work that serves a home (a well its family will fetch from) gains that family this much
# trust (TownSocial.adjust_trust; the brief's quarter step, as a petition's "not now" costs).
const COMMISSION_SERVED_TRUST: float = 0.25
# The petition for a commons (TownPetitions.COMMONS): a storehouse is asked for while at least
# COMMONS_PETITION_OPEN_FOOD food lies in the open and under COMMONS_PETITION_ROOFED_SHARE of the store
# is under a roof; a well by a family whose water takes POLICY_SIGNAL_WATER_SHARE of its day (the
# reading the Village signal uses) with no well planned that it would fetch from.
const COMMONS_PETITION_OPEN_FOOD: float = 150.0
const COMMONS_PETITION_ROOFED_SHARE: float = 0.5

# --- Defense (docs/FIRST_STAGE_LOOP.md, milestone 5; TownDefense) ---
# From BANDITS_FROM_DAY, every BANDIT_ROLL_INTERVAL_DAYS outside winter, a band takes to the road
# toward a town with BANDIT_MONTHLY_CHANCE by how traders reach it, times the town's temptation
# (its stores' worth in grain against TEMPTING_STORE_GRAIN, between TEMPTATION_MIN and _MAX). It is
# seen BANDIT_WARNING_DAYS before it comes, with strength BANDIT_BASE_STRENGTH times temptation
# (plus 0-1, at most BANDIT_MAX_STRENGTH). A kept watch post guards with WATCH_POST_GUARD, each of
# up to MILITIA_FAMILIES called-up families with MILITIA_GUARD. A band meeting less guard takes
# RAID_TAKE_SHARE of the food, tools, and wood, less in proportion to the guard it met, leaving
# RAID_FOOD_KEPT_DAYS of food; every family loses RAID_CONTENTMENT_LOSS contentment.
const BANDITS_FROM_DAY: int = 360
const BANDIT_ROLL_INTERVAL_DAYS: int = 30
const BANDIT_MONTHLY_CHANCE: Dictionary = {"crossroads": 0.12, "road": 0.08, "river": 0.04}
const TEMPTING_STORE_GRAIN: float = 3000.0
const TEMPTATION_MIN: float = 0.5
const TEMPTATION_MAX: float = 2.0
const BANDIT_WARNING_DAYS: int = 10
const BANDIT_BASE_STRENGTH: float = 2.0
const BANDIT_MAX_STRENGTH: int = 5
const WATCH_POST_GUARD: int = 2
const MILITIA_GUARD: int = 1
const MILITIA_FAMILIES: int = 3
const RAID_TAKE_SHARE: float = 0.3
const RAID_FOOD_KEPT_DAYS: float = 30.0
const RAID_CONTENTMENT_LOSS: int = 1

# --- Errands (docs/TOWN_BUILDING_MODEL.md, Errands) ---
# Round trips a day each family makes from home besides work (TownErrands): to the store for
# food and goods every three days, to the nearest bank for water daily, to the woods' edge for
# firewood every four days, and to visit kin weekly. They wear paths and trample fields, and cost
# the family's workplace nothing. Cultural values will shape them per family later.
const ERRAND_ROUND_TRIPS_PER_DAY: Dictionary = {
	"store": 1.0 / 3.0,
	"water": 1.0,
	"firewood": 0.25,
	"kin": 1.0 / 7.0,
}

# --- Water (URB1a, behind the city meta "urb1_water"; TownWater; docs/sprint/briefs/URB1_urban_pressures.md) ---
# Water costs a family's day. Each person needs WATER_LITRES_PER_PERSON a day (Sphere's minimum for
# drinking, cooking and hygiene) and a trip carries WATER_CARRY_LITRES, so a family of five makes 2.5
# round trips to its nearest drinking water (a river or lake bank, or a finished well; never the
# sea). The walk there and back over today's ground, as a share of DAY_EFFORT_TILES, comes out of
# the family's day before side work and its holding, at most WATER_TIME_CAP (about 2.5 hours, from
# reading DAY_EFFORT_TILES as a ten-hour day; the brief's calibration). Past it, or with no drinking
# water at all, the family carries less and the day is a short-water day. A well serves WELL_PEOPLE
# comfortably (Sphere 2018: 250 people per well); past that each trip waits WELL_QUEUE_TILES of
# effort for each further WELL_PEOPLE drawing on it. A bank has no queue: it is many tiles. A well is
# dug by the families it serves, or commissioned by the player, of timber or stone like any
# communal building, and on a hill the dig takes WELL_HILL_WORK_FACTOR times the work. Path wear
# keeps today's one water trip a day (ERRAND_ROUND_TRIPS_PER_DAY), so URB1a moves one variable.
const WATER_LITRES_PER_PERSON: float = 15.0
const WATER_CARRY_LITRES: float = 30.0
const WATER_TIME_CAP: float = 0.25
const WELL_PEOPLE: int = 250
const WELL_QUEUE_TILES: float = 10.0
const WELL_HILL_WORK_FACTOR: float = 2.0
# Each month at most this many families, the longest walks first, look for ground to dig a well on.
const WELL_SITERS_ASKED: int = 3
# A family choosing a home site (HomeSites, "Water at hand") weighs each tile of straight distance to
# drinking water by this much per daily trip: half the walk to work's weight, since it is a short
# errand a child can share; a family of five then weighs water a little above its work.
const WATER_SITE_WEIGHT: float = 0.5

# --- Fields (docs/TOWN_BUILDING_MODEL.md, Fields and fences) ---
# People who walk through a field (not along its edge) trample it: each daily trip across a field
# costs it this share of its harvest, up to the max. A field's own family does not count.
const FIELD_TRAMPLE_LOSS_PER_TRIP: float = 0.02
const FIELD_TRAMPLE_MAX_LOSS: float = 0.4
# A fence keeps everyone else out of a field or a yard, and off its edges; it is built like
# anything else. Wood and work follow the fence's length: a 3x3 field takes 4 wood and 2
# family-days, a 2x2 house 3 wood and about 1.3.
const FENCE_EDGE_TILES_PER_WOOD: float = 3.0
const FENCE_WORK_DAYS_PER_EDGE_TILE: float = 1.0 / 6.0

# --- Woodland (docs/TOWN_BUILDING_MODEL.md, Woodland) ---
# A woodcutter's family fells the woods the player marked for clearing as the place it cuts its
# wood (its output is unchanged): a wooded tile takes this many full working days.
const CLEAR_DAYS_PER_TILE: float = 2.0
# With no woods marked, a woodcutter cuts the trees nearest it, slowly (owner, 2026-10-27: a tile
# about every 20 working days, some 16 a year). Since sprint S2 that pace follows from its wood: a
# woodcutter's wood comes out of the trees it fells, and a mature wooded tile holds TIMBER_PER_TILE
# wood, so a full woodcutter (WOODCUTTER_WOOD_PER_DAY) fells about 16 tiles a year, and with nothing
# left to fell it brings in nothing. Woods that
# spread grow in young, with YOUNG_WOODS_TIMBER, and gain TIMBER_GROWTH_PER_YEAR each spring until
# mature (about ten years). A woodcutter cuts its full rate from trees within
# WOODCUTTER_FULL_DISTANCE tiles of its middle (the reach it was placed by), and less the farther it
# must go, with no floor (S13; owner, 2026-11-07).
const TIMBER_PER_TILE: int = 135
const YOUNG_WOODS_TIMBER: int = 15
const TIMBER_GROWTH_PER_YEAR: int = 12
const WOODCUTTER_FULL_DISTANCE: float = 6.0
# Clearing only clears; land marked to till becomes farmland after this many full working days
# of a field's family (TownFarmland), its harvest unchanged.
const TILL_DAYS_PER_TILE: float = 3.0
# Forest expansion (TownWoodland.spread_forest), once a year. Woods beyond the town map's edge
# count too: the woods at the edge are taken to go on past it. Every open tile that can grow woods
# and has woods on a side (not just a corner) may become woods. Woods within
# FOREST_INFLUENCE_RADIUS steps (|dx| + |dy|) push it: each wooded tile adds
# FOREST_INFLUENCE_DECAY ^ (steps - 1), so a side neighbour adds 1, a corner 0.5, three steps
# 0.25. The year's chance for a total influence I is
#   FOREST_SPREAD_MAX_CHANCE * (1 - (1 - FOREST_SPREAD_BASE_CHANCE / FOREST_SPREAD_MAX_CHANCE) ^ I),
# which is the base chance beside a lone wooded tile (I = 1), about 2.6% on a long straight edge
# (I = 3.75), 3.8% for a tile ringed by woods (I = 11), and never more than the max. A big forest
# spreads faster in all only because it has more edge; woods further away add nothing.
# Placeholders until tile size and the game's pace are calibrated: a town tile is a quarter of a
# regional tile, and a year is 360 days (6 minutes at 1x).
const FOREST_SPREAD_BASE_CHANCE: float = 0.01
const FOREST_SPREAD_MAX_CHANCE: float = 0.04
const FOREST_INFLUENCE_RADIUS: int = 3
const FOREST_INFLUENCE_DECAY: float = 0.5
# The year's spread is chosen at the start of spring and grows in a tile at a time, each on its
# own day between spring and the end of autumn (owner, 2026-10-27): the first three seasons.
const FOREST_GROWING_DAYS: int = 270

# --- Product lines (ProductLines; docs/PRODUCTION_LINES_AS_BUILT.md) ---
# First numbers, not yet measured: the owner asked for the lines first and the tuning after
# (2026-12-22). Every line good, trade and gear is read only where a town has the lines on.
# Product families (owner, 2026-12-22): one building makes a family of goods, and its level limits
# which: 1 hand work, 2 a workshop, 3 only a building specialised in it (LineSpecialties). Beside a trade's own good
# (PRODUCTION: a farm's grain, a toolmaker's tools), a run takes `inputs` and gives `yield` (1 if left
# out) from `level` up. Better ways come first; a good listed twice has a plain way too, so a missing
# input never stops it. `food`: food of that kind (TownFood). `land`: what the place must have.
# `digs`: that deposit, underfoot; `gathers`: that deposit, from anywhere on the town's land. `seasons`: the only ones it is made in.
const LINE_RECIPES: Dictionary = {
	"farm": [{"good": "flax", "level": 1, "land": "fertile", "inputs": {}, "seasons": [1, 2]}, {"good": "fruit", "level": 2, "food": true, "inputs": {}, "seasons": [1, 2]},
		{"good": "cider", "level": 3, "inputs": {"food": 1}, "yield": 2, "seasons": [2, 3]}, {"good": "honey", "level": 3, "inputs": {}, "seasons": [1, 2]}, {"good": "pickles", "level": 3, "food": true, "inputs": {"salt": 1}, "yield": 6}, {"good": "pickles", "level": 3, "food": true, "inputs": {}, "yield": 4}, {"good": "wine", "level": 3, "inputs": {}, "seasons": [2]}],
	"herder": [{"good": "cheese", "level": 2, "food": true, "inputs": {"milk": 3, "salt": 1}, "yield": 5}, {"good": "cheese", "level": 1, "food": true, "inputs": {"milk": 3}, "yield": 3},
		{"good": "butter", "level": 3, "food": true, "inputs": {"milk": 3}, "yield": 4}, {"good": "fine_wool", "level": 3, "inputs": {"wool": 2}}, {"good": "felt", "level": 3, "inputs": {"wool": 2}}, {"good": "oxen", "level": 3, "inputs": {"straw": 4}},
		{"good": "horses", "level": 3, "land": "horses", "inputs": {"straw": 4, "food": 2}}, {"good": "horses", "level": 3, "keeps": {"horses": 2}, "pace": 0.4, "inputs": {"straw": 4, "food": 2}}],
	"woodcutter": [{"good": "potash", "level": 1, "inputs": {"wood": 2}}, {"good": "pitch", "level": 2, "inputs": {"wood": 2}}, {"good": "charcoal", "level": 2, "inputs": {"wood": 4}},
		{"good": "resin", "level": 3, "inputs": {"wood": 2}}],
	"fisher": [{"good": "preserves", "level": 2, "food": true, "inputs": {"food": 8, "salt": 1}, "yield": 8}, {"good": "preserves", "level": 1, "food": true, "inputs": {"food": 4, "wood": 1}, "yield": 4}, {"good": "salt", "level": 2, "land": "sea", "inputs": {}},
		{"good": "salted_fish", "level": 3, "food": true, "inputs": {"food": 8, "salt": 1, "casks": 1}, "yield": 10}, {"good": "salted_fish", "level": 3, "food": true, "inputs": {"food": 8, "salt": 1}, "yield": 8}, {"good": "lamp_oil", "level": 3, "inputs": {"food": 2}}],
	"hunter": [{"good": "preserves", "level": 1, "food": true, "inputs": {"food": 4, "wood": 1}, "yield": 4},
		{"good": "fur_coats", "level": 3, "inputs": {"furs": 2}}, {"good": "bows", "level": 3, "inputs": {"wood": 1, "flax": 1}, "yield": 2}, {"good": "bows", "level": 3, "inputs": {"wood": 2}},
		{"good": "arrows", "level": 2, "inputs": {"wood": 1, "iron": 1}, "yield": 24}, {"good": "arrows", "level": 2, "inputs": {"wood": 1}, "yield": 6}, {"good": "crossbows", "level": 3, "inputs": {"planks": 1, "steel": 1, "rope": 1}, "yield": 2}],
	"quarry": [{"good": "sand", "level": 2, "land": "sand", "gathers": "sand", "inputs": {}}, {"good": "grindstones", "level": 3, "inputs": {"stone_blocks": 2}}],
	"mine": [{"good": "coal", "level": 1, "land": "coal", "digs": "coal", "inputs": {}}, {"good": "copper", "level": 1, "land": "copper", "digs": "copper", "inputs": {}}, {"good": "tin", "level": 2, "land": "tin", "digs": "tin", "inputs": {}}, {"good": "salt", "level": 2, "land": "salt", "digs": "salt", "inputs": {}}],
	"joiner": [{"good": "baskets", "level": 1, "inputs": {"straw": 2}}, {"good": "baskets", "level": 1, "inputs": {"wood": 1}},
		{"good": "planks", "level": 2, "inputs": {"logs": 1}, "yield": 2}, {"good": "planks", "level": 2, "inputs": {"wood": 2}}, {"good": "beams", "level": 2, "inputs": {"logs": 1}},
		{"good": "casks", "level": 2, "inputs": {"planks": 1, "pitch": 1}, "yield": 2}, {"good": "casks", "level": 2, "inputs": {"planks": 1}}, {"good": "furniture", "level": 2, "inputs": {"planks": 2}},
		{"good": "ploughs", "level": 2, "inputs": {"beams": 1, "iron": 1}, "yield": 2}, {"good": "ploughs", "level": 2, "inputs": {"beams": 1}},
		{"good": "carts", "level": 3, "inputs": {"planks": 2, "iron": 1}, "yield": 2}, {"good": "carts", "level": 3, "inputs": {"planks": 2}},
		{"good": "boats", "level": 3, "inputs": {"planks": 2, "pitch": 1}, "yield": 2}, {"good": "boats", "level": 3, "inputs": {"planks": 3}}, {"good": "carved_goods", "level": 3, "inputs": {"wood": 1, "tools": 1}},
		{"good": "buckets", "level": 3, "inputs": {"planks": 1, "iron": 1}, "yield": 10}, {"good": "buckets", "level": 3, "inputs": {"planks": 1}, "yield": 2}, {"good": "lacquerware", "level": 3, "inputs": {"planks": 1, "resin": 1}, "yield": 2}, {"good": "treenware", "level": 3, "inputs": {"wood": 1}}, {"good": "mats", "level": 3, "inputs": {"straw": 2}},
		{"good": "shields", "level": 2, "inputs": {"planks": 2, "leather": 1}, "yield": 2}, {"good": "shields", "level": 2, "inputs": {"planks": 2}}, {"good": "ballistas", "level": 3, "inputs": {"beams": 3, "rope": 3, "iron": 2}},
		{"good": "catapults", "level": 3, "inputs": {"beams": 5, "rope": 4, "iron": 2}}, {"good": "rams", "level": 3, "inputs": {"beams": 4, "rope": 1, "iron": 1}}],
	"stoneworks": [{"good": "cut_stone", "level": 1, "inputs": {"stone_blocks": 1}}, {"good": "paving_stones", "level": 2, "inputs": {"stone_blocks": 1}, "yield": 2}, {"good": "millstones", "level": 2, "inputs": {"stone_blocks": 3}},
		{"good": "mortar", "level": 2, "inputs": {"lime": 1, "stone_blocks": 1}, "yield": 2}, {"good": "masonry", "level": 3, "inputs": {"cut_stone": 1, "mortar": 1}}, {"good": "statues", "level": 3, "inputs": {"cut_stone": 1, "tools": 1}}],
	"potter": [{"good": "bricks", "level": 1, "digs": "clay", "inputs": {"wood": 1}}, {"good": "lime", "level": 1, "land": "limestone", "inputs": {"stone_blocks": 1, "wood": 1}, "yield": 2},
		{"good": "tiles", "level": 2, "inputs": {"bricks": 1, "wood": 1}}, {"good": "glazed_ware", "level": 2, "inputs": {"potash": 1, "wood": 1}, "yield": 2},
		{"good": "glass", "level": 3, "inputs": {"sand": 1, "potash": 1, "lime": 1, "wood": 1}, "yield": 4}, {"good": "glass", "level": 3, "inputs": {"potash": 1, "lime": 1, "wood": 1}, "yield": 3}, {"good": "glass", "level": 3, "inputs": {"potash": 1, "wood": 1}},
		{"good": "fine_ware", "level": 3, "inputs": {"potash": 1, "wood": 2}, "yield": 2}],
	"bloomery": [{"good": "bronze", "level": 1, "inputs": {"copper": 2, "tin": 1}, "yield": 3}, {"good": "steel", "level": 3, "inputs": {"iron": 1, "charcoal": 2}}, {"good": "steel", "level": 3, "inputs": {"iron": 1, "coal": 2}}],
	"toolmaker": [{"good": "iron_tools", "level": 3, "inputs": {"steel": 1}, "yield": 2}, {"good": "iron_tools", "level": 2, "inputs": {"iron": 1, "charcoal": 1}}, {"good": "iron_tools", "level": 2, "inputs": {"iron": 1, "coal": 1}}, {"good": "iron_tools", "level": 2, "inputs": {"iron": 1, "wood": 4}},
		{"good": "bronze_tools", "level": 2, "inputs": {"bronze": 1}}, {"good": "metalware", "level": 2, "inputs": {"copper": 1}, "yield": 2},
		{"good": "weapons", "level": 3, "inputs": {"steel": 1, "wood": 1}, "yield": 2}, {"good": "weapons", "level": 2, "inputs": {"iron": 1, "wood": 1}},
		{"good": "spears", "level": 2, "inputs": {"iron": 1, "wood": 2}, "yield": 3}, {"good": "spears", "level": 2, "inputs": {"bronze": 1, "wood": 2}, "yield": 2}, {"good": "helmets", "level": 3, "inputs": {"iron": 1}, "yield": 2}, {"good": "helmets", "level": 3, "inputs": {"bronze": 1}},
		{"good": "mail", "level": 3, "inputs": {"iron": 2}}, {"good": "plate_armour", "level": 3, "inputs": {"steel": 2, "leather": 1}},
		{"good": "nails", "level": 3, "inputs": {"iron": 1}, "yield": 8}, {"good": "cutlery", "level": 3, "inputs": {"steel": 1}, "yield": 4}, {"good": "cutlery", "level": 3, "inputs": {"iron": 1}, "yield": 2}, {"good": "jewellery", "level": 3, "inputs": {"copper": 1}}, {"good": "jewellery", "level": 3, "inputs": {"bronze": 1}}],
	"weaver": [{"good": "rope", "level": 1, "inputs": {"flax": 1}}, {"good": "linen", "level": 2, "inputs": {"flax": 2}}, {"good": "fine_cloth", "level": 3, "inputs": {"linen": 1, "bark": 1}}, {"good": "fine_cloth", "level": 3, "inputs": {"clothing": 1, "bark": 1}},
		{"good": "blankets", "level": 3, "inputs": {"wool": 2}}, {"good": "sailcloth", "level": 3, "inputs": {"flax": 3}}, {"good": "nets", "level": 3, "inputs": {"rope": 1}}, {"good": "tailored_clothes", "level": 3, "inputs": {"fine_wool": 1, "fine_cloth": 1}, "yield": 3}, {"good": "tailored_clothes", "level": 3, "inputs": {"linen": 1}}, {"good": "tailored_clothes", "level": 3, "inputs": {"clothing": 1}}, {"good": "paper", "level": 3, "inputs": {"linen": 1}, "yield": 4}, {"good": "paper", "level": 3, "inputs": {"flax": 2}}, {"good": "books", "level": 3, "inputs": {"paper": 2, "leather": 1}, "yield": 2}, {"good": "books", "level": 3, "inputs": {"paper": 2}},
		{"good": "padded_armour", "level": 3, "inputs": {"linen": 2, "wool": 1}}, {"good": "padded_armour", "level": 3, "inputs": {"linen": 3}}],
	"tannery": [{"good": "leather", "level": 2, "inputs": {"hides": 1, "bark": 1}, "yield": 2}, {"good": "leather", "level": 1, "inputs": {"hides": 1}}, {"good": "candles", "level": 1, "inputs": {"tallow": 1}, "yield": 2}, {"good": "soap", "level": 2, "inputs": {"tallow": 1, "potash": 1}, "yield": 2},
		{"good": "shoes", "level": 3, "inputs": {"leather": 1}, "yield": 2}, {"good": "harness", "level": 3, "inputs": {"leather": 2}}, {"good": "leather_armour", "level": 3, "inputs": {"leather": 3}}],
	"miller": [{"good": "flour", "level": 1, "inputs": {"food": 1}}, {"good": "bread", "level": 2, "food": true, "inputs": {"flour": 4, "wood": 1}, "yield": 6}, {"good": "bread", "level": 2, "food": true, "inputs": {"flour": 4, "coal": 1}, "yield": 6}, {"good": "ale", "level": 2, "inputs": {"food": 2}, "yield": 2},
		{"good": "honey_cakes", "level": 3, "inputs": {"flour": 1, "honey": 1}, "yield": 2}, {"good": "lamp_oil", "level": 3, "inputs": {"flax": 1}}],
}
# The same family of goods where the land lacks what its usual workplace stands on: a mine on other
# minerals than iron, a kiln away from clay, a furnace away from ore. They make only what is listed.
const LINE_STANDS_FOR: Dictionary = {"coal_mine": "mine", "limeworks": "potter", "bronze_foundry": "bloomery"}
const LINE_STANDS_WITHOUT: Dictionary = {"limeworks": "clay", "bronze_foundry": "iron"}
# Runs a day at full work (hand work makes TIER0_OUTPUT_FRACTION of it). Fruit feeds as many as the
# grain it takes the day from (FARM_FOOD_PER_DAY), so an orchard never costs a town food.
const LINE_RATE: Dictionary = {
	"flax": 2.0, "fruit": FARM_FOOD_PER_DAY, "cheese": 1.0, "potash": 1.0, "pitch": 1.0, "charcoal": 1.5, "preserves": 1.5, "salt": 1.5, "coal": 3.0, "copper": 1.5, "tin": 1.0,
	"baskets": 1.0, "planks": 1.5, "beams": 1.5, "casks": 1.0, "furniture": 0.7, "ploughs": 0.4, "carts": 0.3, "boats": 0.3, "carved_goods": 1.0,
	"cut_stone": 2.0, "paving_stones": 1.0, "millstones": 0.3, "mortar": 1.0, "masonry": 1.5, "statues": 0.5, "bricks": 2.0, "lime": 1.0, "tiles": 2.0, "glazed_ware": 0.7, "glass": 0.7,
	"bronze": 0.7, "steel": 0.5, "iron_tools": 0.5, "bronze_tools": 0.7, "metalware": 0.7, "weapons": 0.5, "rope": 1.0, "linen": 1.0, "fine_cloth": 1.0,
	"leather": 1.0, "candles": 1.0, "soap": 1.0, "flour": 8.0, "bread": 2.0, "ale": 1.0,
	"cider": 1.0, "honey": 1.0, "pickles": 1.0, "wine": 2.0, "butter": 1.0, "fine_wool": 1.0, "felt": 1.0, "oxen": 0.1, "horses": 0.08, "resin": 1.0, "salted_fish": 1.0, "lamp_oil": 1.0, "fur_coats": 0.7, "bows": 0.5, "sand": 3.0, "grindstones": 0.5, "buckets": 0.7, "lacquerware": 0.5, "treenware": 1.0, "mats": 1.0, "fine_ware": 0.5, "nails": 0.5, "cutlery": 0.5, "jewellery": 0.3, "blankets": 0.7, "sailcloth": 0.7, "nets": 1.0, "tailored_clothes": 0.5, "paper": 0.7, "books": 0.3, "shoes": 0.7, "harness": 0.5, "honey_cakes": 1.0,
	"spears": 0.7, "shields": 0.7, "arrows": 1.0, "crossbows": 0.3, "padded_armour": 0.5, "leather_armour": 0.5, "helmets": 0.4, "mail": 0.3, "plate_armour": 0.15, "ballistas": 0.1, "catapults": 0.1, "rams": 0.15,
}
# The homes a town needs before families take up a family of goods with no trade of its own.
const LINE_HOMES: Dictionary = {"joiner": 5, "tannery": 6, "miller": 8, "stoneworks": 8, "limeworks": 8, "coal_mine": 10, "bronze_foundry": 12}
# The deposits laid on the town map (MineralDeposits), rarest first: each takes tiles the ones before it
# left. One chance per LINE_DEPOSIT_CELL square of town tiles, times LINE_DEPOSIT_RICH in the share of
# the planet that is that kind's own country (LINE_DISTRICT_SHARE) and LINE_DEPOSIT_THIN elsewhere.
# `land`: hill (hillside and rock) or open (level ground). `radius`: smallest and largest, in tiles.
const LINE_DEPOSIT_CELL: int = 24
const LINE_DISTRICT_SHARE: float = 0.35
const LINE_DISTRICT_FREQUENCY: float = 0.006
const LINE_DEPOSIT_RICH: float = 2.2
const LINE_DEPOSIT_THIN: float = 0.2
const LINE_DEPOSITS: Dictionary = {
	"tin": {"chance": 0.18, "radius": [1.5, 2.5], "land": "hill"},
	"copper": {"chance": 0.3, "radius": [1.5, 3.0], "land": "hill"},
	"iron": {"chance": 0.2, "radius": [2.0, 3.5], "land": "hill"},
	"salt": {"chance": 0.05, "radius": [1.0, 2.0], "land": "open"},
	"coal": {"chance": 0.05, "radius": [2.0, 4.0], "land": "open"},
	"stone": {"chance": 0.25, "radius": [2.0, 3.5], "land": "hill"},
	"clay": {"chance": 0.06, "radius": [2.0, 3.5], "land": "open"},
	"sand": {"chance": 0.05, "radius": [1.5, 3.0], "land": "open"},
}
# What a tile of the lines' own deposits holds (stone, clay and iron have theirs above).
const LINE_DEPOSIT_UNITS: Dictionary = {"coal": 600, "copper": 300, "tin": 200, "salt": 400, "sand": 400}
# What a trade needs from others before its hand work becomes a workshop (LineNeeds): ways to meet it,
# best first. Growing food, felling, fishing, hunting, carpentry and toolmaking need nothing, so there is
# always somewhere to start.
const LINE_BUILD_NEEDS: Dictionary = {
	"mine": [{"beams": 6, "rope": 2}],
	"coal_mine": [{"beams": 6, "rope": 2}],
	"quarry": [{"beams": 2, "rope": 2}],
	"bloomery": [{"bricks": 8}, {"stone_blocks": 8}],
	"bronze_foundry": [{"bricks": 8}, {"stone_blocks": 8}],
	"potter": [{"bricks": 6}, {"stone_blocks": 6}],
	"limeworks": [{"stone_blocks": 6}, {"bricks": 6}],
	"miller": [{"millstones": 1}, {"cut_stone": 4}, {"stone_blocks": 6}],
	"tannery": [{"casks": 2}],
	"weaver": [{"planks": 4}],
	"stoneworks": [{"beams": 2}],
}
# And before a workshop becomes a specialised building (LineSpecialties), over LINE_WORKS_COST. Growing and
# keeping food is never locked (orchards, market gardens, dairies, smokehouses): towns live on it. A deep
# mine wants tools of metal beside its timber.
const LINE_SPECIALTY_NEEDS: Dictionary = {
	"iron_mine": [{"beams": 12, "rope": 4, "iron_tools": 2}, {"beams": 12, "rope": 4, "bronze_tools": 2}],
	"colliery": [{"beams": 12, "rope": 4, "iron_tools": 2}, {"beams": 12, "rope": 4, "bronze_tools": 2}],
	"copper_mine": [{"beams": 12, "rope": 4, "iron_tools": 2}, {"beams": 12, "rope": 4, "bronze_tools": 2}],
	"tin_mine": [{"beams": 12, "rope": 4, "iron_tools": 2}, {"beams": 12, "rope": 4, "bronze_tools": 2}],
	"salt_mine": [{"beams": 12, "rope": 4, "iron_tools": 2}, {"beams": 12, "rope": 4, "bronze_tools": 2}],
	"bee_garden": [{"baskets": 4}],
	"vineyard": [{"casks": 4}],
	"shearing_barn": [{"planks": 6}],
	"ox_yard": [{"beams": 2}],
	"horse_yard": [{"beams": 2, "rope": 2}],
	"logging_camp": [{"rope": 2}],
	"tar_works": [{"bricks": 4}, {"stone_blocks": 4}],
	"ash_house": [{"casks": 1}],
	"saltworks": [{"metalware": 2}, {"bricks": 6}, {"stone_blocks": 6}],
	"salting_house": [{"casks": 4}],
	"fish_oil_house": [{"pottery": 4}, {"casks": 2}],
	"furriers_lodge": [{"leather": 2}],
	"block_quarry": [{"beams": 4, "rope": 4}],
	"sand_pit": [{"baskets": 4}],
	"grindstone_yard": [{"beams": 2}],
	"sawmill": [{"iron": 2}, {"bronze": 2}, {"stone_blocks": 4}, {"rope": 4}],
	"cooperage": [{"iron": 2}, {"rope": 2}],
	"cabinetmaker": [{"planks": 6}],
	"cartwright": [{"beams": 4}],
	"boatyard": [{"beams": 4, "rope": 2}],
	"turners_shop": [{"rope": 1}],
	"masons_lodge": [{"beams": 4, "rope": 2}],
	"stonecutters_yard": [{"beams": 4, "rope": 2}],
	"paviours_yard": [{"carts": 1}, {"rope": 2}],
	"sculptors_studio": [{"iron_tools": 1}, {"bronze_tools": 1}, {"tools": 6}],
	"pottery_house": [{"bricks": 8}, {"stone_blocks": 8}],
	"brickyard": [{"planks": 6}],
	"tilery": [{"bricks": 8}, {"stone_blocks": 8}],
	"lime_kiln": [{"stone_blocks": 8}, {"bricks": 8}],
	"glasshouse": [{"bricks": 10}, {"stone_blocks": 10}],
	"fine_ware_kiln": [{"bricks": 10}, {"stone_blocks": 10}],
	"ironworks": [{"leather": 2, "bricks": 8}, {"leather": 2, "stone_blocks": 8}],
	"steelworks": [{"leather": 2, "bricks": 12}, {"leather": 2, "stone_blocks": 12}],
	"bronze_foundry": [{"leather": 2, "bricks": 8}, {"leather": 2, "stone_blocks": 8}],
	"toolsmith": [{"leather": 1}],
	"armourer": [{"leather": 2, "iron": 2}],
	"weaponsmith": [{"grindstones": 1}, {"leather": 2}],
	"shield_maker": [{"leather": 2}, {"rope": 2}],
	"siege_yard": [{"beams": 8, "rope": 4, "iron": 2}, {"beams": 8, "rope": 8}],
	"quilter": [{"planks": 4}],
	"leather_armourer": [{"leather": 4}],
	"coppersmith": [{"copper": 2}],
	"nailer": [{"iron": 2}],
	"cutler": [{"grindstones": 1}, {"cut_stone": 2}],
	"jeweller": [{"copper": 2}, {"bronze": 2}],
	"wool_weavers": [{"planks": 6}],
	"linen_house": [{"planks": 6}],
	"ropewalk": [{"planks": 6}],
	"dyeworks": [{"casks": 4}],
	"tailor": [{"linen": 2}, {"leather": 2}],
	"paper_house": [{"casks": 2}],
	"tanyard": [{"casks": 4}],
	"cobbler": [{"leather": 2}],
	"saddler": [{"leather": 4}],
	"chandler": [{"metalware": 1}, {"pottery": 2}, {"casks": 1}],
	"soapworks": [{"metalware": 1}, {"casks": 2}],
	"grain_mill": [{"millstones": 2}, {"cut_stone": 8}, {"stone_blocks": 12}],
	"bakehouse": [{"bricks": 8}, {"stone_blocks": 8}],
	"brewhouse": [{"casks": 4}],
	"oil_press": [{"beams": 2}],
}
# The good that holds a dug mine's roof up; without any it falls to a hand-dug pit's pace.
const LINE_PROPS: Dictionary = {"mine": "beams", "coal_mine": "beams"}
# What a good a lock waits for counts as, in days waited that month, however many families are held up.
const LINE_LOCK_WAIT_DAYS: int = 4
# What a workshop needs to become a specialised building (LineSpecialties), and the homes the town needs.
const LINE_WORKS_COST: Dictionary = {"wood": 16, "tools": 3}
const LINE_WORKS_DAYS: float = 12.0
const LINE_WORKS_HOMES: int = 6
# How much faster a specialised building makes its own goods than a workshop, and as much more a day's
# pull toward them; then what weighs in choosing what to become.
const LINE_SPECIALTY_BONUS: float = 0.5
const LINE_SPECIALTY_LEAN: float = 0.3
const LINE_SPECIALTY_LACK_WEIGHT: float = 2.0
const LINE_SPECIALTY_CRAFT_WEIGHT: float = 2.0
const LINE_SPECIALTY_VALUE_WEIGHT: float = 0.75
const LINE_SPECIALTY_OTHERS_WEIGHT: float = 1.5
# A family gets better at the goods it makes most: up to LINE_CRAFT_BONUS more of them, halfway there
# after LINE_CRAFT_DAYS, and it leans as far toward making them. From LINE_KNOWN_FOR it is known for one.
const LINE_CRAFT_BONUS: float = 0.3
const LINE_CRAFT_DAYS: float = 180.0
const LINE_KNOWN_FOR: float = 0.4
# A family whose own good the town lives on (food, wood, tools) turns to its others only with this
# share of what the town wants of it in store.
const LINE_ESSENTIAL_FIRST: float = 0.5
# Days of eating, and of tool upkeep, the town wants in store; and of each made food, a home.
const LINE_FOOD_WANTED_DAYS: float = 120.0
const LINE_TOOLS_WANTED_DAYS: int = 360
const LINE_MADE_FOOD_PER_HOME: float = 15.0
# What falls out of ordinary work for each unit it makes, with no family of its own.
const LINE_BY_PRODUCTS: Dictionary = {
	"woodcutter": {"bark": 0.1}, "farm": {"straw": 0.15}, "hunter": {"hides": 0.12, "furs": 0.05, "tallow": 0.05},
	"herder": {"milk": 2.0, "hides": 0.3, "tallow": 0.2},
}
# A proper woodcutter sets this share of its felling aside as logs, while the town has wood for
# LINE_LOG_WOOD_DAYS and logs are wanted.
const LINE_LOG_SHARE: float = 0.3
const LINE_LOG_WOOD_DAYS: int = 180
# Gear the town keeps: the trades it helps (empty: all), how much more they make when every one has
# its `per` units, and the share that wears out in a year.
const LINE_GEAR: Dictionary = {
	"ploughs": {"trades": ["farm"], "bonus": 0.15, "per": 1.0, "wear": 0.25},
	"potash": {"trades": ["farm"], "bonus": 0.05, "per": 2.0, "wear": 1.0},
	"millstones": {"trades": ["miller"], "bonus": 0.5, "per": 1.0, "wear": 0.2},
	"boats": {"trades": ["fisher"], "bonus": 0.2, "per": 1.0, "wear": 0.2},
	"rope": {"trades": ["fisher", "mine", "coal_mine", "quarry"], "bonus": 0.1, "per": 2.0, "wear": 0.6},
	"leather": {"trades": ["farm", "toolmaker", "bloomery", "bronze_foundry"], "bonus": 0.08, "per": 1.0, "wear": 0.4},
	"beams": {"trades": ["mine", "quarry", "coal_mine"], "bonus": 0.2, "per": 4.0, "wear": 0.5},
	"weapons": {"trades": ["hunter"], "bonus": 0.15, "per": 1.0, "wear": 0.25},
	"oxen": {"trades": ["farm"], "bonus": 0.2, "per": 1.0, "wear": 0.1},
	"harness": {"trades": ["farm"], "bonus": 0.08, "per": 1.0, "wear": 0.3},
	"bows": {"trades": ["hunter"], "bonus": 0.15, "per": 1.0, "wear": 0.3},
	"nets": {"trades": ["fisher"], "bonus": 0.15, "per": 1.0, "wear": 0.5},
	"sailcloth": {"trades": ["fisher"], "bonus": 0.1, "per": 1.0, "wear": 0.3},
	"grindstones": {"trades": ["toolmaker", "joiner", "stoneworks", "miller"], "bonus": 0.1, "per": 1.0, "wear": 0.3},
	"nails": {"trades": ["joiner"], "bonus": 0.15, "per": 6.0, "wear": 1.0},
	"carts": {"trades": [], "bonus": 0.05, "per": 0.5, "wear": 0.2},
	"paving_stones": {"trades": [], "bonus": 0.05, "per": 6.0, "wear": 0.05},
}
# Better tools: the upkeeps one of them stands for, best first.
const LINE_TOOL_LIFE: Dictionary = {"iron_tools": 5, "bronze_tools": 3}
# Casks and baskets keep this much of the store's open food each, at this share of the open rate.
const LINE_KEEPERS: Dictionary = {"casks": {"holds": 40.0, "rate": 0.4, "wear": 0.2}, "baskets": {"holds": 10.0, "rate": 0.8, "wear": 0.5}}
# A good beyond this many in store a home (at least LINE_STOCK_MIN) is made no more.
const LINE_STOCK_PER_HOME: float = 1.5
const LINE_STOCK_MIN: int = 12
const LINE_STOCK_FACTOR: Dictionary = {"dried_fish": 6.0, "smoked_meat": 6.0, "flour": 6.0, "milk": 2.0, "logs": 2.0, "coal": 2.0}
# Families take the lines up only while the town's food isn't this insecure, and at most this share
# of them; a mill or brewery leaves this many days of food in store.
const LINE_FOOD_INSECURITY_MAX: float = 0.3
const LINE_FAMILY_SHARE: float = 0.4
const LINE_FOOD_LEFT_DAYS: float = 60.0
const LINE_WAITS_WEIGHT: float = 1.0
const LINE_WAITS_FULL_DAYS: int = 10
# A workplace with nothing to work for this many days lets its family go.
const LINE_IDLE_DAYS: int = 60
# A second craft at home (SecondCraft). First guesses: docs/RESEARCH_QUESTIONS.md asks for the real ones.
# The most of a day it may take (owner's go-ahead on FAMILY_WORK_PROPOSAL decision 2), and the least worth starting.
const CRAFT_MOST: float = 0.5
const CRAFT_LEAST: float = 0.1
const CRAFT_STEPS: Array[float] = [0.0, 0.15, 0.3, 0.5]
# How full the town's stock of a workshop's goods is when its days begin to fall empty.
const CRAFT_SLACK_FROM: float = 0.8
# How far ahead a family counts what other homes will make of the same good.
const CRAFT_AHEAD_DAYS: float = 90.0
const CRAFT_LACK_WEIGHT: float = 2.5
const CRAFT_FREE_WEIGHT: float = 0.75
const CRAFT_WINTER_WEIGHT: float = 0.75
const CRAFT_DRAWN_WEIGHT: float = 0.75
const CRAFT_VALUE_WEIGHT: float = 0.4
const LINE_TRADER_EXTRA_KINDS: int = 2
# Worth in grain, for dividing work's worth and for traders. A good is worth at least what goes into it at these
# prices, or no family would make it (FamilyMarket.inputs_outworth; product_lines_validation checks).
const LINE_VALUE_IN_GRAIN: Dictionary = {
	"logs": 2.0, "planks": 3.0, "beams": 4.0, "bark": 1.0, "straw": 0.5, "baskets": 3.0, "casks": 5.0, "furniture": 12.0, "carts": 20.0, "boats": 20.0, "ploughs": 18.0, "pitch": 5.0, "potash": 5.0,
	"hides": 3.0, "furs": 10.0, "leather": 6.0, "tallow": 2.0, "candles": 4.0, "soap": 6.0, "milk": 1.0, "flour": 1.1, "ale": 3.0, "salt": 5.0, "glass": 14.0, "glazed_ware": 9.0,
	"flax": 2.0, "linen": 8.0, "rope": 5.0, "fine_cloth": 16.0, "iron_tools": 45.0, "steel": 48.0, "weapons": 45.0, "metalware": 12.0, "copper": 8.0, "tin": 14.0, "coal": 3.0, "bronze": 18.0, "bronze_tools": 28.0, "millstones": 15.0,
	"cider": 3.0, "honey": 5.0, "wine": 8.0, "fine_wool": 9.0, "felt": 9.0, "oxen": 60.0, "horses": 90.0, "resin": 6.0, "lamp_oil": 4.0, "fur_coats": 24.0, "bows": 15.0, "sand": 0.5, "grindstones": 8.0, "buckets": 4.0, "lacquerware": 16.0, "treenware": 3.0, "mats": 2.0, "fine_ware": 18.0, "nails": 4.0, "cutlery": 16.0, "jewellery": 40.0, "blankets": 10.0, "sailcloth": 12.0, "nets": 7.0, "tailored_clothes": 20.0, "paper": 5.0, "books": 30.0, "shoes": 8.0, "harness": 16.0, "honey_cakes": 5.0,
	"spears": 13.0, "shields": 8.0, "arrows": 1.5, "crossbows": 35.0, "padded_armour": 25.0, "leather_armour": 22.0, "helmets": 18.0, "mail": 75.0, "plate_armour": 120.0, "ballistas": 110.0, "catapults": 125.0, "rams": 65.0,
}
# Arms, armour and engines (TownArms): the kind of each, what one adds to the guard of whoever carries it
# (0: it only besieges), the share of the store that wears out in a year, and how many a town keeps to sell
# while its nation is at war. Then the arrows an archer shoots in a fight, and the part of what is carried
# that a fight breaks or loses.
const LINE_ARMS: Dictionary = {
	"weapons": {"kind": "weapon", "guard": 0.5, "wear": 0.0, "war_stock": 6},
	"spears": {"kind": "weapon", "guard": 0.3, "wear": 0.05, "war_stock": 12},
	"crossbows": {"kind": "bow", "guard": 0.5, "wear": 0.05, "war_stock": 4},
	"bows": {"kind": "bow", "guard": 0.35, "wear": 0.0, "war_stock": 6},
	"arrows": {"kind": "arrows", "guard": 0.0, "wear": 0.05, "war_stock": 120},
	"plate_armour": {"kind": "body", "guard": 0.7, "wear": 0.03, "war_stock": 2},
	"mail": {"kind": "body", "guard": 0.5, "wear": 0.03, "war_stock": 4},
	"leather_armour": {"kind": "body", "guard": 0.3, "wear": 0.08, "war_stock": 6},
	"padded_armour": {"kind": "body", "guard": 0.2, "wear": 0.1, "war_stock": 6},
	"shields": {"kind": "shield", "guard": 0.3, "wear": 0.08, "war_stock": 12},
	"helmets": {"kind": "helmet", "guard": 0.2, "wear": 0.03, "war_stock": 6},
	"ballistas": {"kind": "engine", "guard": 1.0, "wear": 0.08, "war_stock": 1},
	"catapults": {"kind": "engine", "guard": 0.0, "wear": 0.1, "war_stock": 1},
	"rams": {"kind": "engine", "guard": 0.0, "wear": 0.1, "war_stock": 2},
	"horses": {"kind": "mount", "guard": 0.5, "wear": 0.08, "war_stock": 3},
}
const ARMS_ARROWS_A_FIGHT: int = 12
const ARMS_LOST_A_FIGHT: float = 0.15
# Battles by cohort (TownBattle; docs/MILITARY_UNITS_AND_BATTLES_PROPOSAL.md, M1; off until a town's switch).
# What one fighter of each role is worth with its main arm in hand: "attack" in the clash and the melee,
# "volley" before it, the three defences, the share of armour it gets through, "siege" against posts and
# gates, "speed", what it can "carry" off, and arrows shot in a volley. "charge" multiplies an attacker's
# opening rush. The horse roles are for families who can
# ride, on the town's horses.
const BATTLE_ROLES: Dictionary = {
	"hearth_levy": {"name": "levy with farm tools", "tags": [], "attack": 0.85, "volley": 0.0, "def_melee": 0.85, "def_ranged": 0.7, "def_charge": 0.7, "armour_pierce": 0.0, "siege": 0.05, "speed": 1.0, "carry": 40.0, "ammo_use": 0, "charge": 1.0},
	"spear_levy": {"name": "spear levy", "tags": ["reach"], "attack": 0.9, "volley": 0.0, "def_melee": 1.1, "def_ranged": 0.8, "def_charge": 1.5, "armour_pierce": 0.1, "siege": 0.05, "speed": 1.0, "carry": 130.0, "ammo_use": 0, "charge": 1.0},
	"footmen": {"name": "footmen", "one": "footman", "tags": ["line"], "attack": 1.2, "volley": 0.0, "def_melee": 1.15, "def_ranged": 0.8, "def_charge": 0.9, "armour_pierce": 0.2, "siege": 0.05, "speed": 1.0, "carry": 130.0, "ammo_use": 0, "charge": 1.1},
	"archers": {"name": "archers", "one": "archer", "tags": ["shooter", "light"], "attack": 0.5, "volley": 1.0, "def_melee": 0.7, "def_ranged": 0.8, "def_charge": 0.6, "armour_pierce": 0.0, "siege": 0.0, "speed": 1.1, "carry": 130.0, "ammo_use": 12, "charge": 1.0},
	"crossbowmen": {"name": "crossbowmen", "one": "crossbowman", "tags": ["shooter"], "attack": 0.5, "volley": 0.95, "def_melee": 0.75, "def_ranged": 0.9, "def_charge": 0.6, "armour_pierce": 0.5, "siege": 0.0, "speed": 0.95, "carry": 130.0, "ammo_use": 12, "charge": 1.0},
	"skirmishers": {"name": "skirmishers", "one": "skirmisher", "tags": ["light"], "attack": 0.8, "volley": 0.3, "def_melee": 0.8, "def_ranged": 1.0, "def_charge": 0.7, "armour_pierce": 0.0, "siege": 0.05, "speed": 1.3, "carry": 130.0, "ammo_use": 0, "charge": 1.1},
	"light_horse": {"name": "light horse", "tags": ["mounted", "light"], "attack": 1.1, "volley": 0.3, "def_melee": 0.95, "def_ranged": 0.9, "def_charge": 1.0, "armour_pierce": 0.1, "siege": 0.0, "speed": 2.0, "carry": 200.0, "ammo_use": 0, "charge": 1.3},
	"heavy_horse": {"name": "heavy horse", "tags": ["mounted", "line"], "attack": 1.6, "volley": 0.0, "def_melee": 1.4, "def_ranged": 1.0, "def_charge": 1.2, "armour_pierce": 0.3, "siege": 0.0, "speed": 1.6, "carry": 160.0, "ammo_use": 0, "charge": 1.6},
	"engine_crew": {"name": "engine crew", "tags": ["engine"], "attack": 0.7, "volley": 2.0, "def_melee": 0.9, "def_ranged": 1.0, "def_charge": 0.8, "armour_pierce": 0.6, "siege": 0.1, "speed": 0.6, "carry": 20.0, "ammo_use": 0, "charge": 1.0},
	"siege_crew": {"name": "siege crew", "tags": ["engine"], "attack": 0.5, "volley": 0.0, "def_melee": 0.7, "def_ranged": 0.9, "def_charge": 0.6, "armour_pierce": 0.0, "siege": 1.0, "speed": 0.6, "carry": 60.0, "ammo_use": 0, "charge": 1.0},
}
# The role each arm in hand makes of a fighter.
const BATTLE_ARM_ROLES: Dictionary = {"weapons": "footmen", "spears": "spear_levy", "bows": "archers", "crossbows": "crossbowmen", "ballistas": "engine_crew", "catapults": "siege_crew", "rams": "siege_crew"}
# What each thing carried besides the main arm adds to its bearer; "armour" is the share of a blow it turns.
const BATTLE_KIT: Dictionary = {
	"weapons": {"attack": 0.4},
	"spears": {"attack": 0.3, "def_charge": 0.3},
	"padded_armour": {"armour": 0.12},
	"leather_armour": {"armour": 0.15},
	"mail": {"armour": 0.3, "speed": -0.1},
	"plate_armour": {"armour": 0.42, "speed": -0.15},
	"helmets": {"armour": 0.06},
	"harness": {"attack": 0.1, "def_melee": 0.1, "def_charge": 0.1},
	"shields": {"def_melee": 0.2, "def_ranged": 0.3, "def_charge": 0.15, "speed": -0.05},
}
# Armour from which a kit is medium, and heavy.
const BATTLE_KIT_BANDS: Array[float] = [0.1, 0.28]
# Soft counters: in a phase, what fighters of one tag do to those of another ("" anyone). Tags are the
# role's, with "shielded" where at least half the cohort has shields. They multiply, within the cap.
const BATTLE_COUNTERS: Array[Dictionary] = [
	{"phase": "volley", "by": "shooter", "on": "shielded", "factor": 0.8},
	{"phase": "volley", "by": "shooter", "on": "light", "factor": 1.15},
	{"phase": "charge", "by": "mounted", "on": "", "factor": 1.25},
	{"phase": "charge", "by": "mounted", "on": "reach", "factor": 0.65},
	{"phase": "charge", "by": "", "on": "shielded", "factor": 0.9},
	{"phase": "melee", "by": "reach", "on": "mounted", "factor": 1.2},
	{"phase": "melee", "by": "light", "on": "line", "factor": 0.85},
	{"phase": "melee", "by": "line", "on": "light", "factor": 1.1},
]
const BATTLE_COUNTER_CAP: Array[float] = [0.65, 1.35]
# The ground: what it does to the blows of each tag, and to the defenders' own staying power. A site this
# wooded or this rough counts as woods or hills.
const BATTLE_GROUND: Dictionary = {
	"open": {"name": "open ground", "by": {"mounted": 1.1}, "defence": 1.0},
	"woods": {"name": "the woods' edge", "by": {"mounted": 0.75, "light": 1.1, "shooter": 0.9}, "defence": 1.0},
	"hills": {"name": "broken, hilly ground", "by": {"mounted": 0.75}, "defence": 1.1},
}
const BATTLE_WOODS_FROM: float = 0.4
const BATTLE_HILLS_FROM: float = 0.4
# The share of a side a fair match loses to a volley, a charge and a round of melee; the most rounds; the
# luck of each blow, and of a side's whole day, either way; and the loss at which a band, and families before their own homes, break.
const BATTLE_VOLLEY_PACE: float = 0.25
const BATTLE_CHARGE_PACE: float = 0.12
const BATTLE_MELEE_PACE: float = 0.22
const BATTLE_ROUNDS: int = 6
const BATTLE_LUCK: float = 0.2
const BATTLE_FORTUNE: float = 0.25
const BATTLE_BAND_BREAKS: float = 0.4
const BATTLE_HOME_BREAKS: float = 0.5
# Fighting at home; a keeper's practice; and each post's cover while it stands (up to two count), which
# engines and rams wear away.
const BATTLE_HOME_DEFENCE: float = 1.15
const BATTLE_KEEPER_SKILL: float = 1.5
const BATTLE_POST_COVER: float = 0.35
const BATTLE_POSTS_COUNTED: int = 2
# The most of a broken side its pursuers catch, by how much faster they are.
const BATTLE_PURSUIT: float = 0.1
# A bandit gang, by role; it carries off no more than its own can bear.
const BATTLE_BAND_ROLES: Dictionary = {"skirmishers": 0.5, "spear_levy": 0.25, "archers": 0.25}
# What becomes of a fallen defender: killed or badly or lightly wounded, else only battered. Armour lowers
# the first, and being broken raises it. Days until each wound heals. A bad wound can kill a family's fighter
# at mid-recovery if the family is then in a month of severe hunger or cold.
const BATTLE_KILLED: float = 0.2
const BATTLE_SEVERE: float = 0.25
const BATTLE_LIGHT: float = 0.35
const BATTLE_KILLED_BROKEN: float = 1.25
const WOUND_LIGHT_DAYS: int = 20
const WOUND_SEVERE_DAYS: int = 60
const WOUND_DEATH_CHANCE: float = 0.3
# Horses (HorseCountry): the share of the planet that is horse country, how slowly it changes from place to
# place, and how open a site must be for herds there, for a few there, and for a few anywhere. How fast a
# horse yard fills from only a few. A town keeps horses for this share of its defenders.
const HORSE_DISTRICT_SHARE: float = 0.35
const HORSE_DISTRICT_FREQUENCY: float = 0.003
const HORSE_OPEN_HERDS: float = 0.5
const HORSE_OPEN_FEW: float = 0.3
const HORSE_OPEN_ANYWHERE: float = 0.75
const HORSE_FEW_PACE: float = 0.5
const HORSE_DEFENDERS: float = 0.5
# Families who ride at least this well fight mounted; a horse without harness carries its rider less well,
# and is lost this much more often.
const HORSE_RIDE_FROM: float = 0.15
const HORSE_BAREBACK: float = 0.85
const HORSE_BAREBACK_LOST: float = 1.5
# Military skill (MilitarySkill): the levels from which a fighter is drilled, seasoned and a veteran; how much
# better full skill in the role, and in holding a line, makes one; and how much more a side that holds its
# line loses before it breaks.
const MILITARY_BANDS: Array[float] = [0.15, 0.45, 0.75]
const MILITARY_SKILL_BONUS: float = 0.5
const MILITARY_FORMATION_BONUS: float = 0.25
const MILITARY_STEADY: float = 0.15
# The trades, and the goods made well, that give a head start in a skill, and how much of one.
const MILITARY_FROM_TRADES: Dictionary = {"archery": ["hunter"], "riding": ["herder"], "siegecraft": ["toolmaker", "joiner", "stoneworks"]}
const MILITARY_FROM_CRAFTS: Dictionary = {"riding": ["horses", "harness", "carts"]}
const MILITARY_HEAD_START: float = 0.25
# Learned of what is left to learn: in a fight, in a day on watch, in a day's drill (more beside a family of
# teachers). Days in which unused skill would fade, the least worth telling the
# player and the least kept (well under one day's gain on watch), and what children learn of it.
const MILITARY_FIGHT_GAIN: float = 0.08
const MILITARY_WATCH_GAIN: float = 0.001
const MILITARY_DRILL_GAIN: float = 0.012
const MILITARY_TAUGHT: float = 1.25
const MILITARY_RUST_DAYS: float = 1080.0
const MILITARY_WORTH_NAMING: float = 0.02
const MILITARY_FORGOTTEN: float = 0.0005
const MILITARY_INHERITED: float = 0.5
# The watch's drill: one day in so many. The militia's musters: the first days of each season. What a day's
# drill uses: arrows for each archer, and the part of each arm it wears out. What a resented muster costs.
const MILITARY_DRILL_EVERY: Dictionary = {"none": 0, "light": 10, "regular": 4}
const MILITARY_SEASON_DAYS: int = 90
const MILITARY_MUSTER_DAYS: int = 3
const MILITARY_DRILL_ARROWS: int = 4
const MILITARY_DRILL_WEAR: float = 0.01
const MILITARY_MUSTER_RESENTED: int = 1
# Culture in a fight (WarCulture; M3). What each value makes of a family's fighter: factors on its blows by
# phase ("volley", "charge", the first round's "clash", the later rounds' "grind"), on what it withstands
# ("guard"), on its pace after a broken foe and away from a victor ("pursuit", "escape"), on its chance to be
# killed when it falls ("killed"), on arms broken ("gear") and on how much luck sways it ("luck"); and what it
# adds to the loss at which its side breaks ("steady"). "when" holds more of the same for a condition
# (WarCulture.get_conditions). Every value costs something as well as gives it. "ways" says it to the player,
# "told" in a report.
const WAR_VALUES: Dictionary = {
	"martial": {"charge": 1.08, "clash": 1.08, "grind": 1.05, "steady": 0.03, "ways": "strike harder, and grow restless in a long peace", "told": "Martial families met the band blow for blow."},
	"peaceable": {"charge": 0.92, "clash": 0.92, "grind": 0.95, "steady": -0.03, "killed": 0.85, "ways": "strike softly, and bring their wounded home alive", "told": "Peaceable families had no heart for the fight, but left few dead."},
	"defenders": {"charge": 0.95, "when": {"home": {"guard": 1.1, "steady": 0.04}, "away": {"clash": 0.9, "grind": 0.9, "steady": -0.05}}, "ways": "stand firm before their own homes, and march out unwillingly", "told": "They fought for their own doors, and stood firm.", "told_away": "They were far from their own doors, and their hearts were not in it."},
	"conquerors": {"charge": 1.08, "guard": 0.94, "when": {"away": {"clash": 1.1, "grind": 1.05}}, "ways": "fight best on others' land, and guard their own carelessly", "told": "Would-be conquerors ran out to meet the band and left their cover.", "told_away": "They took the fight to the enemy, as they like it best."},
	"honor_bound": {"steady": 0.08, "killed": 1.2, "escape": 0.8, "ways": "will not give ground, and die for it", "told": "Honor-bound families would not give ground."},
	"pragmatic": {"steady": -0.05, "killed": 0.85, "escape": 1.3, "ways": "leave a lost fight early, and live", "told": "Pragmatic families would not die for a store."},
	"mercenary": {"when": {"paid": {"charge": 1.08, "clash": 1.08, "grind": 1.08, "steady": 0.03}, "unpaid": {"clash": 0.94, "grind": 0.94, "steady": -0.08}}, "ways": "fight well for pay, and poorly without it", "told": "Mercenary families fought for what they were paid."},
	"shield": {"when": {"together": {"guard": 1.06, "steady": 0.03}, "alone": {"charge": 0.96}}, "ways": "hold a tight line together, and are lost alone", "told": "Families of the shield held the line together."},
	"communal_labor": {"when": {"together": {"guard": 1.08}, "alone": {"clash": 0.94, "steady": -0.02}}, "ways": "cover each other in a line, and falter alone", "told": "They worked as one, shield by shield."},
	"solitary": {"charge": 1.08, "volley": 1.04, "grind": 0.94, "ways": "start fiercely, and tire of a long fight", "told": "Each fought alone: fierce at first, then tiring."},
	"surging": {"charge": 1.12, "clash": 1.1, "grind": 0.9, "ways": "win in the first rush or not at all", "told": "They threw all they had into the first rush."},
	"steady": {"luck": 0.7, "gear": 0.8, "grind": 1.05, "charge": 0.94, "ways": "are slow to strike, sure to last, and careful of their arms", "told": "Steady hands wore the band down."},
	"perfectionist": {"volley": 1.05, "gear": 0.7, "luck": 0.85, "charge": 0.94, "ways": "are exact, slow, and keep their arms whole", "told": "Every blow was placed with care."},
	"expedient": {"charge": 1.05, "gear": 1.25, "ways": "are quick, and hard on their arms", "told": "They fought with whatever came to hand, and broke much of it."},
	"forest": {"when": {"woods": {"volley": 1.12, "charge": 1.08, "guard": 1.05}, "open": {"grind": 0.95}}, "ways": "ambush among trees, and dislike open ground", "told": "The band was met among the trees by people who knew them."},
	"open_country": {"when": {"open": {"charge": 1.06, "pursuit": 1.15}, "woods": {"volley": 0.94, "clash": 0.95}}, "ways": "fight best where they can see far", "told": "On open ground they saw the band coming and ran it down."},
	"road": {"pursuit": 1.3, "escape": 1.2, "guard": 0.96, "ways": "chase and slip away well, and hold a place badly", "told": "People of the road ran the fight, rather than stood it."},
	"forge_bench": {"gear": 0.75, "when": {"engines": {"volley": 1.1}, "ill_armed": {"steady": -0.03}}, "ways": "keep arms and engines sound, and scorn to fight ill-armed", "told": "Makers of arms kept theirs whole."},
	"cautious": {"guard": 1.06, "charge": 0.92, "killed": 0.9, "pursuit": 0.8, "ways": "keep under cover, and never chase", "told": "They kept to cover and let the band come."},
	"daring": {"charge": 1.14, "clash": 1.04, "killed": 1.2, "pursuit": 1.2, "ways": "rush in, chase hard, and lose more lives", "told": "Daring families rushed the band."},
	"omen_watchers": {"when": {"won_last": {"steady": 0.06}, "lost_last": {"steady": -0.07}}, "ways": "take heart from a victory, and lose it after a defeat", "told": "They remembered how the last fight went, and read this one by it."},
}
# A value held strongly counts this much more; the most all of a family's values change one thing, and the most
# they and its neighbours change where a side breaks; what each point of friendship or grudge between those
# standing together adds to that; the share of a side that must stand together to fight as one.
const WAR_VALUE_STRONG: float = 1.5
const WAR_VALUE_CAP: Array[float] = [0.75, 1.3]
const WAR_STEADY_CAP: float = 0.15
const WAR_BOND: float = 0.02
const WAR_TOGETHER: float = 0.5
# Long peace: days after which a town that has neither fought nor mustered bores its martial families, each season.
const WAR_PEACE_DAYS: int = 1080
# Pay for each fighter, in food's worth: for a fight, and for a season's muster.
const WAR_PAY_FIGHT: float = 30.0
const WAR_PAY_MUSTER: float = 10.0
# Who a band is (TownDefense.raid_kind): what it is called, how often it comes against the others and how much
# oftener in a year of that nation's trouble, its roles, kit and practice, where it breaks, and what it takes
# to send it off for each of its number, in food. "herds" bands come only in horse country.
const BATTLE_BANDS: Dictionary = {
	"outlaws": {"name": "outlaws", "odds": 5, "event": "", "roles": BATTLE_BAND_ROLES, "kit": [], "skill": 1.0, "breaks": BATTLE_BAND_BREAKS, "tribute": 50, "says": "Outlaws: quick and lightly armed."},
	"hungry": {"name": "hungry folk", "odds": 2, "event": "poor_harvest", "roles": {"hearth_levy": 0.75, "skirmishers": 0.25}, "kit": [], "skill": 0.9, "breaks": 0.3, "tribute": 20, "says": "Hungry folk with farm tools: they break easily, and little would send them off."},
	"deserters": {"name": "deserters", "odds": 1, "event": "war", "roles": {"spear_levy": 0.5, "footmen": 0.25, "archers": 0.25}, "kit": ["shields"], "skill": 1.2, "breaks": 0.45, "tribute": 80, "says": "Deserters from a war: shielded, drilled and stubborn."},
	"enemy": {"name": "enemy soldiers", "odds": 0, "event": "war", "abroad": true, "roles": {"spear_levy": 0.4, "footmen": 0.3, "archers": 0.3}, "kit": ["shields", "padded_armour"], "skill": 1.2, "breaks": 0.45, "tribute": 100, "says": "Soldiers of the nation's enemy: armed, armoured and drilled."},
	"army": {"name": "a crown's army", "odds": 0, "event": "", "roles": {"spear_levy": 0.4, "footmen": 0.25, "archers": 0.25, "siege_crew": 0.1}, "kit": ["shields", "padded_armour"], "skill": 1.15, "breaks": 0.42, "tribute": 150, "says": "An army: armed, drilled, and with rams for a watch post."},
	"riders": {"name": "raiding riders", "odds": 2, "event": "", "herds": true, "roles": {"light_horse": 0.6, "skirmishers": 0.4}, "kit": [], "skill": 1.0, "breaks": 0.35, "tribute": 60, "says": "Riders: fast on open ground, and helpless against spears."},
}
const BATTLE_BAND_EVENT_ODDS: int = 5
# Families for each raider, at least, in a band that is fought out: a hamlet draws a few, not a troop.
const BATTLE_BAND_FAMILIES: float = 2.0
# A town that paid a band off is thought soft: bands come this much oftener for so many days. What the families
# who hold with it, or are shamed by it, gain or lose in contentment.
const TRIBUTE_TEMPTS: float = 1.5
const TRIBUTE_DAYS: int = 360
const TRIBUTE_FELT: int = 1
const TRIBUTE_SHAMES: Array[String] = ["honor_bound", "martial", "proud", "vindication"]
const TRIBUTE_SUITS: Array[String] = ["peaceable", "pragmatic", "cautious"]
# Fighting traditions (FightingTradition): the name a town's way of fighting earns. "roles" and "values" are
# what its fighters must be and hold, "skill" what they must be practised in, "ground" where. "arms" are what
# it goes on keeping spare. A name only describes: it changes no blow.
const WAR_TRADITIONS: Dictionary = {
	"shieldwall": {"name": "the Hearth Shieldwall", "roles": ["spear_levy"], "kit": "shields", "values": ["communal_labor", "defenders", "shield"], "skill": "formation", "ground": [], "arms": ["spears", "shields"], "says": "neighbours behind one wall of shields"},
	"bowmen": {"name": "the Woodland Bowmen", "roles": ["archers"], "values": ["forest", "cautious", "solitary"], "skill": "archery", "ground": ["woods", "hills"], "arms": ["bows", "arrows"], "says": "hunters who fight from the trees"},
	"lancers": {"name": "the Road Lancers", "roles": ["light_horse", "heavy_horse"], "values": ["road", "daring", "open_country"], "skill": "riding", "ground": ["open"], "arms": ["horses", "harness"], "says": "riders who meet trouble far from home"},
	"ironline": {"name": "the Ironline", "roles": ["footmen"], "kit": "armour", "values": ["forge_bench", "perfectionist", "steady"], "skill": "bladework", "ground": [], "arms": ["weapons", "mail"], "says": "smiths' families in their own iron"},
	"crossbows": {"name": "the Guild Crossbows", "roles": ["crossbowmen"], "values": ["town_loving", "perfectionist", "lettered", "steady"], "skill": "crossbow", "ground": [], "arms": ["crossbows", "arrows"], "says": "townsfolk who shoot by rule and count"},
	"engineers": {"name": "the Engine Wardens", "roles": ["engine_crew"], "values": ["forge_bench", "curious", "lettered"], "skill": "siegecraft", "ground": [], "arms": ["ballistas"], "says": "makers who guard the town with machines"},
	"company": {"name": "the Free Company", "roles": [], "values": ["mercenary", "coin_minded"], "skill": "", "ground": [], "paid": true, "arms": ["weapons"], "says": "fighters who serve for pay"},
	"rush": {"name": "the Red Rush", "roles": ["hearth_levy", "footmen", "spear_levy"], "values": ["daring", "surging", "martial", "conquerors"], "skill": "formation", "ground": [], "arms": ["weapons"], "says": "families who win in the first rush"},
	"oath": {"name": "the Oathkept", "roles": ["hearth_levy", "footmen", "spear_levy"], "values": ["honor_bound", "ancestral", "proud"], "skill": "formation", "ground": [], "arms": ["shields"], "says": "families sworn never to give ground"},
	"hillfolk": {"name": "the Hill Watch", "roles": ["archers", "spear_levy", "hearth_levy"], "values": ["rooted", "defenders", "cautious"], "skill": "formation", "ground": ["hills"], "arms": ["bows", "spears"], "says": "rooted families on ground they know"},
}
# The share of a town's fighters who must have the role, and hold one of the values, and the mean skill of those
# in the role. Years, and fights, that show it, until it is named; the most that count, so that a strong one
# takes as many to be forgotten; spare arms of its kind the town keeps; the pride of the fighters' families.
const TRADITION_ROLE: float = 0.3
const TRADITION_VALUE: float = 0.5
const TRADITION_SKILL: float = 0.15
const TRADITION_NAMED: int = 3
const TRADITION_MOST: int = 6
const TRADITION_SPARES: int = 3
const TRADITION_PRIDE: int = 1
# The nation at arms (NationArms; M4). What each doctrine buys up in every one of its towns, and the skill its
# drill teaches best; how much dearer those goods are, and how much faster that skill is learned.
const NATION_DOCTRINES: Dictionary = {
	"border_watch": {"name": "a border watch of archers", "goods": ["bows", "crossbows", "arrows"], "skill": "archery"},
	"shieldwall": {"name": "the shield wall", "goods": ["spears", "shields"], "skill": "spear_drill"},
	"skirmish_raid": {"name": "fast raiding", "goods": ["horses", "harness", "bows"], "skill": "riding"},
	"heavy_steel": {"name": "armoured foot", "goods": ["weapons", "helmets", "mail", "plate_armour"], "skill": "bladework"},
	"siegecraft": {"name": "engines and sieges", "goods": ["rams", "catapults", "ballistas"], "skill": "siegecraft"},
	"caravan_escort": {"name": "guarding the roads", "goods": ["crossbows", "horses", "padded_armour"], "skill": "crossbow"},
}
const NATION_DOCTRINE_PRICE: float = 1.2
const NATION_DOCTRINE_DRILL: float = 1.25
# What only a crown that keeps steel to itself may trade.
const NATION_CROWN_STEEL: Array[String] = ["steel", "plate_armour", "mail"]
# The summons in a war year: one fighter for so many families under each levy law (0: none are asked), the most
# asked, the days they are gone, and what a fighter not sent costs, in food's worth. An unpaid refusal costs
# standing twice over.
const NATION_LEVY_FAMILIES: Dictionary = {"militia_only": 0, "shield_families": 10, "house_quotas": 6, "paid_companies": 8}
const NATION_LEVY_MOST: int = 4
# A smaller town than this is asked for no one.
const NATION_LEVY_FROM: int = 6
const NATION_SERVICE_DAYS: int = 90
const NATION_SCUTAGE: float = 120.0
# How a campaign goes: the chance it is won; a fighter's chances to be killed, badly and lightly wounded, eased
# by armour and by treaties that ransom captives; the fights it teaches as much as; the arms that come home.
const NATION_WAR_WON: float = 0.55
const NATION_WAR_KILLED: float = 0.1
const NATION_WAR_SEVERE: float = 0.1
const NATION_WAR_LIGHT: float = 0.2
const NATION_WAR_RANSOM: float = 0.6
const NATION_WAR_FIGHTS: int = 3
const NATION_WAR_ARMS_HOME: float = 0.75
# What a fighter brings home, in food's worth: wages from a paying crown, plunder from a won war.
const NATION_WAR_WAGES: float = 90.0
const NATION_WAR_PLUNDER: float = 120.0
# The town's standing with the crown, either way at most; and what each point takes off the duty on its trade,
# or adds to it.
const NATION_STANDING_MOST: int = 3
const NATION_STANDING_DUTY: float = 0.02
# Fights the forecast fights in its head (TownBattle.get_forecast).
const BATTLE_FORECAST: int = 40
# The band's camp and marching out (TownMarch; M5a). Where a raid came from there is a camp, so many days off;
# it gains a raider each season up to its most, and while it stands bands come this much oftener.
const CAMP_DAYS: Array[int] = [1, 3]
const CAMP_MOST: int = 8
const CAMP_OVER_BAND: int = 2
const CAMP_TEMPTS: float = 1.25
# How hard its own ground makes a camp to take, and the food's worth of goods each raider has put by.
const CAMP_DEFENCE: float = 1.1
const CAMP_HOARD: float = 25.0
# Days one scout is gone. A camp not scouted takes the company a day longer to find, and can surprise it.
const MARCH_SCOUT_DAYS: int = 4
const MARCH_LOST_DAYS: int = 1
const MARCH_SURPRISE: float = 0.85
# The companies a town may send, by families, and the food each fighter eats a day on the way.
const MARCH_COMPANIES: Dictionary = {"company": 3, "host": 6}
const MARCH_FOOD: int = 2
# Away from home a side breaks sooner. After a camp is burned, bands stay away: this share as many come for so
# many days.
const MARCH_BREAKS: float = 0.42
const CAMP_QUIET: float = 0.35
const CAMP_QUIET_DAYS: int = 540
# The world's wars (WorldWars; M5b): how far luck and people decide a campaign, what each character is worth in
# one, the defender's edge, how much stronger wins land, and what each fighter a player's town sends adds.
const WAR_FORTUNE: float = 0.45
const WAR_PEOPLE_WEIGHT: float = 0.35
const WAR_CHARACTER: Dictionary = {"trading": 0.95, "hard_money": 1.1, "grasping": 1.15, "guarded": 1.0}
const WAR_HOME_GROUND: float = 1.05
const WAR_WON_FROM: float = 1.15
const WAR_HELP: float = 0.04
# What taken land's people count for against its own, how much each such region stretches a kingdom (to a least),
# and how much harder it fights for each region lost.
const WAR_TAKEN_PEOPLE: float = 0.3
const WAR_STRETCH: float = 0.09
const WAR_STRETCHED_LEAST: float = 0.5
const WAR_REVENGE: float = 0.2
# In good years, the chance a kingdom settles open land beside it, and how many times its first land it may hold.
const WAR_SETTLE_CHANCE: float = 0.35
const WAR_SETTLE_MOST: float = 1.6
# The month armies reach a town, the days it has to answer, and the army's size: some at least, more for more
# families, up to a most. The crown's men who may come to help, and their practice. What plunder takes.
const WAR_CAMPAIGN_MONTH: int = 5
const WAR_ARMY_DAYS: int = 30
const WAR_ARMY_LEAST: int = 4
const WAR_ARMY_FAMILIES: float = 0.35
const WAR_ARMY_MOST: int = 14
# The men a rising's friends over the border can slip in.
const WAR_RISING_FRIENDS: int = 2
const WAR_RELIEF_MOST: int = 6
const WAR_RELIEF_SKILL: float = 1.2
const WAR_PLUNDER: float = 0.35
# After a rising that failed (LostWar): the part of the army that stays, for how long, what a soldier eats and burns a
# day, and what it does to a family's trust, by what it holds.
const WAR_QUARTERED_PART: float = 0.5
const WAR_QUARTERED_DAYS: int = 720
const WAR_SOLDIER_EATS: float = 1.0
const WAR_SOLDIER_BURNS: float = 0.3
const WAR_LOST_TRUST: float = 0.9
const WAR_LOST_LEANS: Dictionary = {"deferential": 0.3, "hierarchical": 0.2, "cautious": 0.2, "steady": 0.1, "self_governing": -0.3, "free_spirited": -0.2, "shield": -0.2, "daring": -0.2}
# Unrest (0-100) in a town taken, or that opened its gates, and after a failed rising; how much fades a month; and
# from how much it may rise.
const WAR_UNREST_TAKEN: float = 65.0
const WAR_UNREST_OPENED: float = 40.0
const WAR_UNREST_CRUSHED: float = 25.0
const WAR_UNREST_FADES: float = 1.0
const WAR_UNREST_RISES: float = 30.0
# A nation of the player's own (OwnNation): the people it takes to found one, in all the player's towns together. It was
# eight families in one town, and 16 of 24 sensible rulers had a kingdom before their third year (docs/M1_BALANCE.md, 13); what a land held beyond the first
# pays the chest a month, and duty for each person in town, in food's worth; what settlers take with them; how
# much more its own fighters weigh in its wars; and the people it counts for beside a great crown's.
# Money in a town of no nation (FreeCoin): how far ahead, by worth, another coin must be in families' purses to become
# the usual one; the part of a purse each other coin is wanted for, no crown naming one; and what a smith keeps of what
# it strikes.
const FREE_COIN_LEAD: float = 1.5
const FREE_COIN_OTHERS: float = 0.25
const FREE_COIN_SMITH_PART: float = 0.1
const OWN_NATION_PEOPLE: int = 150
const OWN_LAND_INCOME: float = 60.0
const OWN_DUTY_INCOME: float = 8.0
# Its mint (NationMint): the coin struck a month against what families want, by law, and the most of the community's
# metal it may take; trust in a new coin, what light coin, too much coin (from how many times what is wanted) and war
# take off where it settles, and how far it moves a month down and up; what calling light coin in wins back; from where
# trust is poor and where a coin is famed.
const MINT_STRUCK: Dictionary = {"scarce": 0.02, "steady": 0.05, "plentiful": 0.15}
const MINT_METAL_SHARE: float = 0.5
const MINT_TRUST_AT_FIRST: float = 0.6
const MINT_TRUST_LIGHT: float = 0.65
const MINT_TRUST_GLUT: float = 0.25
const MINT_TRUST_GLUT_MOST: float = 0.4
const MINT_GLUT_FROM: float = 1.5
const MINT_TRUST_WAR: float = 0.1
const MINT_TRUST_LOST: float = 0.03
const MINT_TRUST_WON: float = 0.015
const MINT_TRUST_RECALL: float = 0.2
const MINT_TRUST_POOR: float = 0.45
const MINT_TRUST_FAMED: float = 0.95
# Who finds light coin out, who doubts a coin more (or less) than others, and how far doubt turns a family from it.
const MINT_WEIGHERS: Array[String] = ["hard_money", "hagglers", "coin_minded"]
const MINT_DOUBTERS: Dictionary = {"hard_money": 1, "old_ways": 1, "self_governing": 1, "lawful": -1, "hierarchical": -1, "deferential": -1}
const MINT_DOUBT_PER_POINT: float = 0.35
const MINT_DOUBT_PULL: float = 0.6
const MINT_FAITH_LEAST: float = 0.25
const OWN_SETTLE_COST: Dictionary = {"food": 400, "tools": 8, "wood": 60}
const OWN_HELP: float = 0.3
const OWN_PEOPLE: float = 8000.0
# What other crowns think of the player's nation (ForeignAffairs), 0 to 100: where each kind starts and fades back to;
# from where one is friendly, cold, or means harm; and what moves it a month.
const CROWN_REGARD_START: Dictionary = {"trading": 52.0, "hard_money": 46.0, "grasping": 34.0, "guarded": 40.0}
const CROWN_FRIENDLY: float = 65.0
const CROWN_COLD: float = 30.0
const CROWN_GRUDGE: float = 18.0
const CROWN_TRADE_FELT: float = 0.6
const CROWN_TREATY_FELT: float = 0.3
const CROWN_BROKEN_FELT: float = 0.7
const CROWN_WAR_FELT: float = 3.0
const CROWN_FADES: float = 0.03
# For each land the nation holds beyond its first, and the most it comes to.
const CROWN_LANDS_FELT: float = 0.25
const CROWN_LANDS_MOST: float = 1.5
# Treaties: the years one holds, the regard each needs, and how each kind of crown leans toward it.
const TREATY_YEARS: int = 5
const TREATY_NEEDS: Dictionary = {"trade": 55.0, "peace": 50.0, "alliance": 72.0, "marriage": 62.0}
const CROWN_LEANS: Dictionary = {"trading": {"trade": 8.0, "alliance": -5.0}, "hard_money": {}, "grasping": {"trade": -4.0, "peace": -8.0, "alliance": 4.0}, "guarded": {"trade": -4.0, "peace": 8.0}}
# An envoy: how much who they are can weigh, the luck of the day, the days spent there and the way to a crown whose
# towns the nation doesn't trade with, how many families are shown, what a visit alone does, and the gifts, in
# food's worth, with what each does.
const ENVOY_FIT_MOST: float = 12.0
const ENVOY_LUCK: float = 6.0
const ENVOY_STAYS: int = 20
const ENVOY_DAYS_UNKNOWN: int = 35
const ENVOY_CANDIDATES: int = 3
const ENVOY_VISIT_FELT: float = 2.0
const ENVOY_GIFTS: Array[int] = [0, 150, 500]
const ENVOY_GIFT_FELT: Array[float] = [0.0, 5.0, 11.0]
# What a trading treaty leaves of each duty, and of the chest's take at the border; how much of an ally's strength
# comes to the nation's defence, and its men to a besieged town.
const TREATY_DUTY: float = 0.5
const TREATY_INCOME: float = 0.85
const ALLY_STRENGTH: float = 0.5
const ALLY_MEN: int = 2
# A marriage into a ruling house (CrownMarriage): what each home of the family's name is worth to the match beyond its first,
# the most they come to, and what keeping the town is; how the family's own beliefs take it, over the pride most feel; what
# its blood at that court adds to the crown's regard a month, and what holding land it wants takes from it.
const MATCH_HOME: float = 2.5
const MATCH_HOMES_MOST: float = 12.0
const MATCH_KEEPER: float = 6.0
const MATCH_FELT: Dictionary = {"strongest_line": 1, "proud": 1, "cosmopolitan": 1, "clannish": -2, "insular": -2, "close_knit": -1, "egalitarian": -1}
const MATCH_BLOOD_FELT: float = 0.35
const CROWN_WANTS_FELT: float = 0.7
# A word broken: to them, to every other crown, and the families who mind.
const BROKEN_TO_THEM: float = 40.0
const BROKEN_TO_OTHERS: float = 10.0
const BROKEN_WORD_FELT: Array[String] = ["honor_bound", "fair_dealers", "honesty"]
# What crowns ask, in months of the town's food, and what granting or refusing does.
const CROWN_ASKS_FOOD: float = 0.5
const FOREIGN_NEWS_KEPT: int = 3
const CROWN_ASKS_TRIBUTE: float = 0.4
const CROWN_GRANTED_FELT: Dictionary = {"food": 14.0, "fighters": 16.0, "tribute": 8.0, "duty": 8.0}
const CROWN_REFUSED_FELT: Dictionary = {"food": 4.0, "tribute": 12.0, "duty": 4.0}
# How families take each law as it comes into force, and a war of the nation's own making, by value.
const OWN_LAWS_FELT: Dictionary = {
	"weight:light": {"hard_money": -2, "fair_dealers": -1, "hagglers": 1}, "weight:full": {"hard_money": 2, "fair_dealers": 1},
	"mint:plentiful": {"hard_money": -1, "lavish": 1}, "mint:scarce": {"thrifty": 1, "hard_money": 1, "coin_minded": -1},
	"payment:coin": {"coin_minded": 1, "old_ways": -2}, "payment:any": {"old_ways": 1},
	"duty:up": {"coin_minded": -1, "cosmopolitan": -1, "common_stores": 1, "insular": 1}, "duty:down": {"coin_minded": 1, "cosmopolitan": 1, "road": 1},
	"traders:licensed": {"insular": 1, "clannish": 1, "cosmopolitan": -1, "road": -1}, "traders:free": {"cosmopolitan": 1, "road": 1, "insular": -1},
	"foreign:barred": {"insular": 1, "cosmopolitan": -2}, "foreign:changed": {"cosmopolitan": -1}, "foreign:free": {"cosmopolitan": 1, "insular": -1},
	"arming:crown_steel": {"hierarchical": 1, "self_governing": -2, "forge_bench": -1}, "arming:self_armed": {"self_governing": 1, "free_spirited": 1}, "arming:town_standard": {"lawful": 1, "shield": 1, "free_spirited": -1},
	"conduct:plunder": {"conquerors": 1, "mercenary": 1, "honor_bound": -2, "peaceable": -1, "fair_dealers": -1}, "conduct:protected_trade": {"fair_dealers": 1, "peaceable": 1, "coin_minded": 1}, "conduct:ransom_treaty": {"honor_bound": 1, "peaceable": 1},
}
const OWN_WAR_FELT: Dictionary = {"peaceable": -2, "defenders": -1, "conquerors": 2, "martial": 1, "daring": 1}
# Reports a town keeps, and the days the last stays on the Overview.
const BATTLE_REPORTS_KEPT: int = 5
const BATTLE_CARD_DAYS: int = 30
# What answers each need of a home (HomeNeeds) and how many days one lasts a home, plainest first; how many
# of the needs a home must have met to count as having household goods; and the most of its spare food or
# its purse a home gives for one thing.
const HOME_NEED_GOODS: Dictionary = {
	"table": {"treenware": 180, "pottery": 180, "glazed_ware": 360, "metalware": 1080, "cutlery": 1080, "fine_ware": 540},
	"light": {"candles": 30, "lamp_oil": 40},
	"washing": {"buckets": 360, "soap": 45},
	"comfort": {"mats": 180, "baskets": 180, "blankets": 540, "furniture": 1440, "tiles": 1440},
	"treats": {"ale": 20, "cider": 20, "honey_cakes": 15, "honey": 30, "wine": 40},
	"beauty": {"carved_goods": 180, "glass": 1080, "lacquerware": 720, "statues": 1440, "jewellery": 1800},
	"learning": {"books": 1080},
}
const HOME_NEEDS_FOR_GOODS: int = 1
const HOME_NEED_SPENDING: float = 0.2
# The player's own towns supplying one another (SisterTowns): what a town wants to hold for itself, how much over
# that it keeps before it spares any, and how short it is before it asks; a cart's load in food's worth; and, by
# family, the giving that is noticed and that is too much, and the part of the account remembered each season.
const SISTER_FOOD_DAYS: int = 60
const SISTER_WOOD_DAYS: int = 60
const SISTER_WOOD_PER_FAMILY: int = 6
const SISTER_TOOLS_PER_FAMILY: float = 1.5
const SISTER_KEEPS: float = 1.5
const SISTER_LACKS_FROM: float = 0.25
const SISTER_CART: float = 400.0
const SISTER_NOTICED: float = 15.0
const SISTER_TOO_MUCH: float = 60.0
const SISTER_FORGETS: float = 0.6
const SISTER_GLAD: Array[String] = ["sharing", "charitable", "welcoming", "common_stores", "mutual_aid"]
const SISTER_LOATH: Array[String] = ["acquisitive", "private_holdings", "each_to_their_own", "insular", "clannish"]
# Borrowing (TownCredit), in food's worth: what the crown trusts a town for by family, and by each point of standing;
# the merchants' part of that; what each wants back; what is enough of each good and when the town is short of it;
# the days for carts, to pay, to be warned; what the town keeps when it pays and is left when men come to take; what
# other goods are taken at; and how a late debt goes.
const CREDIT_PER_FAMILY: float = 120.0
const CREDIT_BY_STANDING: float = 0.3
const CREDIT_MERCHANTS: float = 0.6
const CREDIT_INTEREST: float = 1.15
const CREDIT_INTEREST_MERCHANTS: float = 1.35
const CREDIT_FOOD_DAYS: int = 45
const CREDIT_WOOD_PER_FAMILY: int = 15
const CREDIT_TOOLS_LEAST: int = 4
const CREDIT_WORTH_IT: float = 0.25
const CREDIT_FOOD_SHORT_DAYS: float = 20.0
const CREDIT_WOOD_SHORT_DAYS: int = 30
const CREDIT_CART_DAYS: int = 8
const CREDIT_DAYS: int = 360
const CREDIT_PROVEN_DAYS: int = 90
const CREDIT_WARN_DAYS: int = 60
const CREDIT_FOOD_KEPT_DAYS: int = 60
const CREDIT_TAKERS_LEAVE_DAYS: int = 15
const CREDIT_GOODS_AT: float = 0.8
const CREDIT_SETTLED: float = 1.0
const CREDIT_LATE_DAYS: int = 90
const CREDIT_LATE_GROWS: float = 1.1
const CREDIT_TAKERS_AFTER: int = 2
const CREDIT_LATE_MOST: int = 5
const CREDIT_SHUT_DAYS: int = 1080
# Working a debt off: a family in how many sends someone, for how long, and what each takes off it.
const CREDIT_WORK_ONE_IN: int = 3
const CREDIT_WORK_DAYS: int = 60
const CREDIT_WORK_WORTH: float = 120.0
const CREDIT_SHAMES: Array[String] = ["self_reliant", "proud"]
# Ways of life (WayOfLife): the values that want each home need and those that spurn it; what living with it
# teaches (none of the values that are temperament, HouseholdCharacter.MIGRATED_VALUES); and how a way reads.
const WAY_WANTS: Dictionary = {
	"table": ["welcoming", "sharing", "charitable", "hearth", "hagglers"],
	"light": ["perfectionist", "keepers_of_craft", "forge_bench", "loom", "devout"],
	"washing": ["lawful", "devout", "hearth_proud", "many_children", "steady"],
	"comfort": ["close_knit", "elder_reverence", "hearth_proud", "many_children", "rooted"],
	"treats": ["festive", "lavish", "free_spirited", "worldly", "surging"],
	"beauty": ["muse", "proud", "monument_makers", "acquisitive", "lavish", "ancestral"],
	"learning": ["lettered", "word", "curious", "teachers", "reformist"],
}
const WAY_SPURNS: Dictionary = {
	"treats": ["austere", "simple_living"], "beauty": ["simple_living", "thrifty", "austere"], "comfort": ["austere"], "learning": ["hands_on", "old_ways"],
}
const WAY_TEACHES: Dictionary = {
	"table": ["welcoming", "sharing", "charitable"], "light": ["keepers_of_craft", "perfectionist"], "washing": ["hearth_proud", "lawful"],
	"comfort": ["close_knit", "rooted"], "treats": ["festive", "lavish"], "beauty": ["proud", "monument_makers", "muse"],
	"learning": ["lettered", "curious", "teachers"], "plain": ["simple_living", "thrifty", "austere"],
}
const WAY_PLAIN_RESENTED: Array[String] = ["lavish", "festive", "hearth_proud", "acquisitive"]
const WAY_PHRASES: Dictionary = {
	"table": "an open table", "light": "work by lamplight", "washing": "a clean house", "comfort": "a warm hearth and a soft bed",
	"treats": "good cheer", "beauty": "fine things", "learning": "books and letters", "plain": "plain living",
}
const WAY_TITLES: Dictionary = {
	"table": "the Open-Handed", "light": "the Lamplit", "washing": "the Clean", "comfort": "the Snug",
	"treats": "the Merry", "beauty": "the Fair", "learning": "the Lettered", "plain": "the Plain",
}
const WAY_WANTS_MOST: int = 2
const WAY_SPENDS_MORE: float = 2.0
# What the town honours: the least days between changes, and how much of it, or with plain living of
# everything for homes, the town sets out to make.
const WAY_HONOUR_DAYS: int = 360
const WAY_HONOURED_MAKES: float = 1.6
const WAY_PLAIN_MAKES: float = 0.4
# Months lived with a need before it can be a way of life, the most counted, and months had before it is missed.
const WAY_LIVED: int = 12
const WAY_LIVED_MOST: int = 36
const WAY_MISSED: int = 6
# What draws a family to one way over another: each strength of a value, honour, admired friends, and habit.
const WAY_TASTE: float = 0.3
const WAY_HONOURED: float = 0.6
const WAY_ADMIRED: float = 0.4
const WAY_KEPT: float = 0.25
# Evidence a month (HouseholdMemory.EVIDENCE_TO_CHANGE moves a value), and the strength daily life can bring it to.
const WAY_EVIDENCE: float = 0.2
const WAY_TEACHES_MOST: int = 2
# Having what it wants keeps a family this content at most.
const WAY_CONTENT: int = 2
# What each need does.
const WAY_LIGHT_PRACTICE: float = 1.25
const WAY_LEARNING_TEACHES: float = 0.25
const WAY_COMFORT_BIRTHS: int = 2
const WAY_BEAUTY_STANDING: float = 0.05
const WAY_TABLE_FRIENDS: int = 2
const WAY_FEAST_MONTH: int = 8
# Fever: the families a town has before it takes hold, a home's chance a month there, how far crowding raises
# it, how it spreads, how washing guards, the days lost, a young child's chance of dying, and homes to be told of.
const WAY_FEVER_FAMILIES: int = 12
const WAY_FEVER: float = 0.012
const WAY_FEVER_CROWD: float = 4.0
const WAY_FEVER_SPREADS: float = 6.0
const WAY_FEVER_WASHED: float = 0.35
const WAY_FEVER_DAYS: int = 14
const WAY_FEVER_KILLS: float = 0.05
const WAY_FEVER_TOLD: int = 3
# A town's name: the least homes and share of homes living a way, the years to earn it and the most counted, how
# many more who live so set out for it, and what its things fetch elsewhere.
const WAY_NAME_HOMES: int = 4
const WAY_NAME_SHARE: float = 0.34
const WAY_NAMED: int = 3
const WAY_NAME_MOST: int = 6
const WAY_DRAWS: int = 3
const WAY_RENOWN: float = 1.2
# Halls given over to a purpose (TownHalls): what it takes to open, the goods any of which keeps it (a month, for
# every HALL_TAKES_PER families), the values it teaches and those it goes against, and its yearly day.
const HALLS: Dictionary = {
	"school": {"name": "school", "does": "Children take more of their family's trades with them", "opens": {"candles": 4, "furniture": 1}, "takes": {"candles": 2, "lamp_oil": 2}, "teaches": ["lettered", "curious", "teachers"], "against": ["hands_on", "old_ways"], "day": "the day of recitals"},
	"shrine": {"name": "shrine", "does": "Families at odds make their peace", "opens": {"candles": 6, "carved_goods": 1}, "takes": {"candles": 2, "lamp_oil": 2}, "teaches": ["devout", "ancestral", "lawful"], "against": ["worldly", "free_spirited"], "day": "the day of remembrance"},
	"bathhouse": {"name": "bathhouse", "does": "Fevers are fewer", "opens": {"buckets": 4, "soap": 4}, "takes": {"soap": 2}, "teaches": ["hearth_proud", "steady", "town_loving"], "against": ["open_country", "simple_living"], "day": "the first warm day"},
	"guildhall": {"name": "guildhall", "does": "Everyone learns a trade faster", "opens": {"tools": 4, "candles": 4}, "takes": {"candles": 2, "lamp_oil": 2}, "teaches": ["keepers_of_craft", "perfectionist", "proud"], "against": ["expedient", "self_reliant"], "day": "the day of masterworks"},
	"alehouse": {"name": "alehouse", "does": "Families who hardly know each other become friends", "opens": {"casks": 2, "ale": 8}, "takes": {"ale": 6, "cider": 6, "wine": 3}, "teaches": ["festive", "welcoming", "worldly"], "against": ["austere", "clannish"], "day": "the opening of the casks"},
	"drill_hall": {"name": "drill hall", "does": "Drill teaches more, and skill at arms lasts longer", "opens": {"spears": 4, "leather": 4}, "takes": {"leather": 1, "rope": 1}, "teaches": ["martial", "defenders", "shield"], "against": ["peaceable", "solitary"], "day": "the day of the games"},
}
const HALL_FAMILIES: int = 5
const HALL_TAKES_PER: int = 6
const HALL_STOCK_MONTHS: int = 3
const HALL_KEEPER_DAYS: int = 40
const HALL_KEEPER_STANDING: float = 0.05
# Years open before it is known, and before it is honoured, and how much more it does with each.
const HALL_AGES: Array[int] = [4, 10]
const HALL_AGE_BONUS: float = 0.25
const HALL_SCHOOL_TEACHES: float = 0.2
const HALL_GUILD_PRACTICE: float = 0.2
const HALL_BATH_FEVER: float = 0.4
const HALL_DRILL: float = 0.25
const HALL_PAIRS: float = 1.5
const HALL_LEANS: float = 2.0
const HALL_EVIDENCE: float = 0.06
const HALL_TEACHES_MOST: int = 2
# Its day: food for the whole town, in days, how often, and what it teaches at once.
const HALL_DAY_MEALS: int = 3
const HALL_DAY_EVERY: int = 360
const HALL_DAY_EVIDENCE: float = 0.4
# Great families (GreatFamilies): homes of one name before the town reckons with them; a feud's beginning (bad
# feelings between two), its end (the mean feeling), its chance a month of drawing in another pair, how bad that
# gets, a feast's meals and the days between, and the trust a judgement costs; and the right to a trade, with what
# each home at it pays a month in food's worth.
const GREAT_HOMES: int = 3
const FEUD_SORE: int = 2
const FEUD_MENDED: float = 0.5
const FEUD_SPREADS: float = 0.3
const FEUD_WORST: int = -2
const FEUD_FEAST_MEALS: int = 4
const FEUD_FEAST_DAYS: int = 90
const FEUD_JUDGED_TRUST: float = 0.5
# What a town lives by teaches (LivedBy): evidence a month for a belief one institution wholly stands for, the strength it
# can bring a belief to, how a hungry month under it counts against, the hungry days that make one, the contentment a good
# one needs, what a broken word weighs, what ownership weighs beside a law, the least lean that teaches, how many beliefs
# at once, how much couples and newcomers lean to it, and when a belief most hold is told of.
const LIVED_EVIDENCE: float = 0.12
const LIVED_TEACHES_MOST: int = 2
const LIVED_TURNS: float = 2.0
const LIVED_HUNGRY_DAYS: int = 5
const LIVED_CONTENT: int = 1
const LIVED_BROKEN: float = 0.5
const LIVED_TENURE: float = 2.0
const LIVED_LEAST: float = 0.2
const LIVED_LESSONS: int = 8
const LIVED_LEANS: float = 3.0
const LIVED_TOLD_FROM: int = 8
# In the quarters: how many in a hundred come over in a month for a whole lesson, and the hardship a family may bear and still
# count the month a good one.
const LIVED_QUARTER_RATE: float = 0.03
const LIVED_QUARTER_WELL: float = 1.0
const LIVED_TOLD_AFTER_DAYS: int = 720
# How families see the land (LandWays; docs/LAND_WAYS.md). The pull a way needs to be held and what holding it adds; what a
# month's lesson weighs, how a lesson fades, the most life can teach, and what a child takes from its parents and from the
# way they kept. Set before any run: one steady lesson moves a family that was already near a way in two to three years, and
# one with no leaning in five or six.
const LAND_WAY_LEAST: float = 1.4
const LAND_WAY_HOLDS: float = 0.4
const LAND_EVIDENCE: float = 0.03
const LAND_FADES: float = 0.997
const LAND_LEAN_MOST: float = 3.0
const LAND_INHERITED: float = 0.8
const LAND_TAUGHT: float = 0.5
# What each way brings home of a full day on fish, game or wood, what each unit costs the stock, and how it weighs on
# keeping the town's rule for its woods.
const LAND_PACE: Dictionary = {"holy": 0.88, "keep": 0.95, "last": 1.0, "take": 1.15}
const LAND_WASTE: Dictionary = {"holy": 0.8, "keep": 0.85, "last": 0.95, "take": 1.3}
const LAND_HEED: Dictionary = {"holy": 0.8, "keep": 1.0, "last": 0.3, "take": -0.6}
# The share of what there was under which it is seen to be going, over which there seems no end to it, and under which
# those who take move on; and the smallest town they leave.
const LAND_THIN: float = 0.6
const LAND_PLENTY: float = 0.9
const LAND_SPENT: float = 0.35
const LAND_MOVES_FROM: int = 10
# Places left alone: the first day one may be asked for, the days between askings, how many families it takes, one place and
# one more for each so many homes up to a most, how far apart, how far from home, the least trees or water in a block of 25, what a kept shore costs
# each fisher and adds to how fish breed, and what an answer does to trust and teaches.
const LAND_ASKS_FROM: int = 360
const LAND_ASKS_EVERY: int = 720
const LAND_ASKERS: int = 2
const LAND_PLACES_PER: int = 25
const LAND_PLACES_MOST: int = 4
const LAND_PLACES_APART: int = 12
const LAND_PLACE_REACH: int = 16
const LAND_GROVE_TILES: int = 14
const LAND_SHORE_TILES: int = 10
const LAND_SHORE_ROW: float = 0.95
const LAND_SHORE_BREEDS: float = 0.15
const LAND_ANSWER_TRUST: float = 0.5
const LAND_ANSWER_TEACHES: float = 0.25
# The town's signs: what the wild counts for beside other work, what the sign it has counts for against a new one, and the
# least that makes one, and the years one stands before another may take its place. Then how many years of the record are kept whole, and when it is thinned.
const LAND_SIGN_WILD: float = 1.6
const LAND_SIGN_KEPT: float = 1.3
const LAND_SIGN_LEAST: float = 2.0
const LAND_SIGN_YEARS: int = 8
const LAND_GENERATION: int = 25
const LAND_YEARS_KEPT: int = 50
# What a town sets in stone (TownMonuments; docs/MONUMENTS.md). How heavy a year must be to be asked about (YearNames' weights),
# how much less where everyone loves monuments, how much more for a kind of year that has a stone already, how many years after, how many families it takes, and the days between askings.
const MONUMENT_LEAST: float = 9.5
const MONUMENT_LOVED: float = 1.5
const MONUMENT_AGAIN: float = 3.0
const MONUMENT_SOON: int = 2
const MONUMENT_ASKERS: int = 2
const MONUMENT_ASKS_EVERY: int = 1800
# One a town can read, and one more for each so many families, up to a most; how many no one can read; how many tiles apart, how
# far from the heart, how many years rubble lies, and how many lost ones are told of.
const MONUMENTS_PER: int = 30
const MONUMENTS_MOST: int = 5
const MONUMENTS_OLD: int = 3
const MONUMENTS_APART: int = 6
const MONUMENT_REACH: int = 14
const MONUMENT_RUBBLE_YEARS: int = 20
const MONUMENTS_TOLD: int = 4
# Each kind: the stage it takes (SettlementStage), what it costs the common store, and the years its words are clear. They are
# faint for as long again, and then no one can read them.
const MONUMENT_FROM: Dictionary = {"cairn": 0, "post": 0, "stone": 2, "pillar": 3, "figure": 4}
const MONUMENT_COST: Dictionary = {"cairn": {}, "post": {"wood": 12}, "stone": {"stone_blocks": 12}, "pillar": {"stone_blocks": 40}, "figure": {"stone_blocks": 150, "tools": 10}}
const MONUMENT_LASTS: Dictionary = {"cairn": 30, "post": 15, "stone": 40, "pillar": 60, "figure": 90}
# How much less each is looked at for every other one, what faint words weigh, how far a town must have turned from what one says
# and how long it must have stood before that is raised, and what an answer does to trust.
const MONUMENT_CROWDS: float = 0.5
const MONUMENT_FAINT: float = 0.6
const MONUMENT_TURNED: float = -0.06
const MONUMENT_TURNS_AFTER: int = 12
const MONUMENT_TRUST: float = 1.0
const MONUMENT_REFUSED: float = 0.3
# The land round the world's other towns (FarLand): the pull of beliefs that makes a people's way, and the years between looking
# again; what each way adds to the woods and fish in a year, what a city's own country gains and what it draws from each town its
# roads reach, and what empty land gains. Then the least that is ever left; under what share a place is bare, who leaves it
# then and how many it feeds from then on; how many families come here for it; and the most of a taken town's trees found gone.
const FAR_WAY_LEAST: float = 0.035
const FAR_WAY_YEARS: int = 10
const FAR_WAY_GROWS: Dictionary = {"holy": 0.01, "keep": 0.012, "last": 0.004, "take": -0.008}
const FAR_CITY_KEEPS: float = 0.006
const FAR_CITY_DRAWS: float = 0.008
const FAR_GROWS: Dictionary = {"woods": 0.02, "fish": 0.05}
const FAR_LEAST: float = 0.03
const FAR_BARE: float = 0.2
const FAR_BARE_LEAVE: float = 0.08
const FAR_BARE_FEEDS: float = 0.94
const FAR_COME: int = 2
const FAR_THIN_MOST: float = 0.6
# What a company or a venture takes from a place abroad in a year, in thousandths of all there was.
const FAR_TAKES: Dictionary = {"last": 12, "take": 220}
# Companies at the gate and the town's own families abroad (LandCompanies): the first day, the days between; the least timber worth
# their coming, the share one that strips takes and one that lasts cuts in a year; what each pays a head, in food's worth, at once or a year, and
# the fewest heads it reckons by; how long each stays; what each takes of the fish in a month; how far from the heart it works
# and how many stumps the map keeps. Then how each way of seeing the land feels about selling it.
const COMPANY_FROM_DAY: int = 540
const COMPANY_EVERY_DAYS: int = 540
const COMPANY_LEAST_TIMBER: int = 4000
const COMPANY_TAKES: float = 0.5
const COMPANY_CUTS: float = 0.04
const COMPANY_PAYS: Dictionary = {"last": 10.0, "take": 60.0}
const COMPANY_PAY_LEAST: float = 25.0
const COMPANY_YEARS: Dictionary = {"last": 10, "take": 2}
const COMPANY_FISHES: Dictionary = {"last": 0.012, "take": 0.09}
const COMPANY_CLEAR_OF_HEART: int = 9
const COMPANY_STUMPS_KEPT: int = 400
const COMPANY_FELT: Dictionary = {"holy": -1.5, "keep": -1.0, "last": 0.2, "take": 0.6}
# From how many families one may go, what it must have of its own, how many may be abroad at once, what each sends home in a
# month, the town's part of it, and what leave or a no does to its trust.
const VENTURE_FROM_FAMILIES: int = 8
const VENTURE_LEAST_WORTH: float = 80.0
const VENTURES_AT_ONCE: int = 3
const VENTURE_SENDS: Dictionary = {"last": 15, "take": 45}
const VENTURE_TOWN_PART: float = 0.34
const VENTURE_TRUST: float = 1.0
# Dried fish and smoked meat (KeptCatch), goods of their own: what each is worth, what is left of a fresh catch once it is kept,
# and the days of eating a town leaves before any is, and how few it is down to when it opens the casks (how much it keeps
# ready to sell is in LINE_STOCK_FACTOR). Then the racks on the town map: what each holds, and the most drawn.
const KEPT_VALUE_IN_GRAIN: Dictionary = {"dried_fish": 2.5, "smoked_meat": 3.0}
const KEPT_LEFT: float = 0.75
const KEPT_FOOD_LEFT_DAYS: float = 45.0
const KEPT_OPEN_DAYS: float = 10.0
# What a trader who deals in them comes for at most, in grain, with the coin to pay for it: they travel by the wagonload.
const KEPT_TRADER_GRAIN: float = 600.0
const KEPT_RACK_HOLDS: float = 40.0
const KEPT_RACKS_MOST: int = 5
# What great families quarrel over (GreatQuarrels): the weight of each cause and of each bond, how far the causes must
# outweigh the bonds before two are at odds, the chance a month of a quarrel for each point of strain, how much worse
# a home thinks of another after one, and how long the matter then rests.
const QUARREL_TRADE: float = 1.0
const QUARREL_BELIEF: float = 0.6
const QUARREL_DEBT: float = 0.8
const QUARREL_DEBT_FROM: float = 10.0
const QUARREL_RIGHT: float = 1.0
const QUARREL_OFFICE: float = 0.4
const QUARREL_WEDDING: float = 0.4
const QUARREL_WEDDINGS_MOST: float = 0.8
const QUARREL_SHARED: float = 0.3
const QUARREL_SHARED_MOST: float = 0.9
const QUARREL_FROM: float = 0.5
const QUARREL_MONTHLY: float = 0.013
const QUARREL_DEPTH: int = 2
const QUARREL_REST_DAYS: int = 360
const RIGHTS_LIKED: Array[String] = ["hierarchical", "traditionalist", "keepers_of_craft"]
const RIGHTS_DISLIKED: Array[String] = ["egalitarian", "self_governing", "free_spirited"]
const RIGHTS_DUES: float = 8.0
# Houses of influence (HouseInfluence): the families from which a town reckons with its houses; the most points a house can have
# for each thing it might hold all of (goods, followers, skill at arms, the watch, a whole town's families looking to it)
# and for a right or the Speaker's place; what the shield's calling is worth beside learned skill; how much of the way its standing
# goes in a month to what it has; the points to lead from, to be before another by, to lead with full strength, and to be said to
# move in a year; renown for a fight won and lost, its most, and what a month leaves of it.
const HOUSES_FROM: int = 24
const HOUSE_GOODS: float = 60.0
const HOUSE_FOLLOWING: float = 60.0
const HOUSE_SKILL: float = 50.0
const HOUSE_WATCH: float = 25.0
const HOUSE_QUARTER: float = 40.0
const HOUSE_RIGHT: float = 8.0
const HOUSE_OFFICE: float = 8.0
const HOUSE_SHIELD: float = 0.2
const HOUSE_SETTLES: float = 0.12
const HOUSE_LEADS_FROM: float = 8.0
const HOUSE_OUSTS: float = 2.0
const HOUSE_FULL: float = 30.0
const HOUSE_MOVES: float = 1.5
const HOUSE_WON: float = 6.0
const HOUSE_LOST: float = 9.0
const HOUSE_RENOWN_MOST: float = 20.0
const HOUSE_FORGETS: float = 0.97
# What leading does, at full strength: how firmly its beliefs are taught (a law is 1), how it draws families to its trade (beside
# FamilyInitiative's terms) and quickens learning it, and how it steadies a line of fighters (MILITARY_STEADY) and their drill.
const HOUSE_TEACHES: float = 0.6
const HOUSE_DRAWS: float = 0.5
const HOUSE_LEARNS: float = 0.25
const HOUSE_STEADIES: float = 0.1
const HOUSE_DRILLS: float = 0.25
# Goods homes use: household goods, or clothing.
const LINE_HOME_GOODS: Array[String] = ["baskets", "candles", "ale", "soap", "glazed_ware", "furniture", "metalware", "glass", "cider", "honey", "wine", "lamp_oil", "buckets", "lacquerware", "treenware", "mats", "fine_ware", "cutlery", "jewellery", "blankets", "books", "honey_cakes"]
const LINE_CLOTHING: Array[String] = ["leather", "linen", "furs", "fine_cloth", "felt", "fur_coats", "tailored_clothes", "shoes"]

static func get_fence_cost(size: Vector2i) -> Dictionary:
	return {"wood": int(ceil(float(2 * (size.x + size.y)) / FENCE_EDGE_TILES_PER_WOOD))}

static func get_fence_work_days(size: Vector2i) -> float:
	return float(2 * (size.x + size.y)) * FENCE_WORK_DAYS_PER_EDGE_TILE

# --- Tools outlook (TOOLW slice 1; ToolOutlook, docs/sprint/briefs/TOOLW_tools_wall.md) ---
# The store reads "short" when the balance is negative and the tools in store last fewer months than this.
const TOOL_OUTLOOK_WARN_MONTHS: float = 24.0
# The nearer threshold the deficit work petition will use (slice 3); the replay reports both.
const TOOL_WORK_PETITION_MONTHS: float = 12.0
# The tools reading of the newcomer and settler by-laws (slice 2): "tools hold at least this many
# months", set in these steps and added at the default. A town that keeps up reads the cap.
const TOOL_OUTLOOK_READING_STEPS: Array[int] = [6, 12, 24, 36]
const TOOL_OUTLOOK_READING_DEFAULT: int = 12
const TOOL_OUTLOOK_READING_CAP: float = 120.0
# A family the town backs in tools while the workplaces use more than are made (tools_deficit_work): the
# term in its own work choice that stands in for the "others already make tools" penalty it skips, sized
# so a backed family can reach OccupationReview.CHANGE_MARGIN against an ordinary holding.
const TOOL_BACKED_DEFICIT_WEIGHT: float = 7.0
# The backing by-law's own reading for a tools deficit (the share of use the makers fall short by, percent).
const TOOL_DEFICIT_READING_STEPS: Array[int] = [10, 20, 30, 50]
const TOOL_DEFICIT_READING_DEFAULT: int = 20
# Winter, in months, for the card that reads the store against the coming winter.
const TOOL_WINTER_MONTHS: float = 3.0

# --- Building materials (sprint S4) ---
# Homes and proper buildings may be built of timber (the costs above), of rough stone, or of dressed
# stone (masonry). Stone keeps a third of the wood (for roof and floors) and replaces the rest:
# STONE_PER_WOOD stone blocks, or MASONRY_PER_WOOD masonry, for each wood. Rough stone is slow to
# raise (STONE_WORK_FACTOR of the work); dressed stone, cut and mortared beforehand, less so. A
# stone building lasts longer between repairs (STONE_UPKEEP_FACTOR times the upkeep interval) and a
# stone home holds its warmth (STONE_HOME_FUEL_FACTOR of a timber home's firewood). Fields, hand work
# and anything costing under STONE_MIN_WOOD wood are timber or nothing.
const MATERIAL_TIMBER: String = "timber"
const MATERIAL_STONE: String = "stone"
const MATERIAL_DRESSED: String = "dressed_stone"
# Brick (sprint S5): fired clay, BRICKS_PER_WOOD for each wood replaced, raised at BRICK_WORK_FACTOR
# of timber's work; it lasts and keeps warm like stone.
const MATERIAL_BRICK: String = "brick"
const MATERIALS: Array[String] = [MATERIAL_TIMBER, MATERIAL_STONE, MATERIAL_DRESSED, MATERIAL_BRICK]
# Walls of earth (LocalMaterials): dug on the spot, so only the third of the wood that stone keeps, and the most labour of all.
const MATERIAL_EARTH: String = "earth"
const EARTH_WORK_FACTOR: float = 1.7
const STONE_PER_WOOD: float = 1.5
const MASONRY_PER_WOOD: float = 0.5
const BRICKS_PER_WOOD: float = 1.0
const BRICK_WORK_FACTOR: float = 1.3
const STONE_MIN_WOOD: int = 4
const STONE_WORK_FACTOR: float = 1.6
const DRESSED_WORK_FACTOR: float = 1.25
const STONE_UPKEEP_FACTOR: float = 1.5
const STONE_HOME_FUEL_FACTOR: float = 0.75

static func can_be_stone(building_type: String) -> bool:
	if building_type == "farm" or BuildingTiers.is_tier0(building_type):
		return false
	return int((BUILD_COSTS.get(building_type, {}) as Dictionary).get("wood", 0)) >= STONE_MIN_WOOD

# Built of stone or brick: lasting and warm.
static func is_stone_material(material: String) -> bool:
	return material == MATERIAL_STONE or material == MATERIAL_DRESSED or material == MATERIAL_BRICK

static func get_build_cost(building_type: String, material: String = MATERIAL_TIMBER) -> Dictionary:
	var cost: Dictionary = (BUILD_COSTS.get(building_type, {}) as Dictionary).duplicate()
	if not (is_stone_material(material) or material == MATERIAL_EARTH) or not can_be_stone(building_type):
		return cost
	var wood: int = int(cost.get("wood", 0))
	var kept: int = int(ceil(float(wood) / 3.0))
	cost["wood"] = kept
	match material:
		MATERIAL_STONE:
			cost["stone_blocks"] = int(ceil(float(wood - kept) * STONE_PER_WOOD))
		MATERIAL_BRICK:
			cost["bricks"] = int(ceil(float(wood - kept) * BRICKS_PER_WOOD))
		MATERIAL_EARTH:
			pass
		_:
			cost["masonry"] = int(ceil(float(wood - kept) * MASONRY_PER_WOOD))
	return cost

static func get_build_work_days(building_type: String, material: String = MATERIAL_TIMBER) -> float:
	var days: float = float(BUILD_WORK_DAYS.get(building_type, BUILD_WORK_DEFAULT_DAYS))
	if can_be_stone(building_type):
		match material:
			MATERIAL_STONE:
				days *= STONE_WORK_FACTOR
			MATERIAL_DRESSED:
				days *= DRESSED_WORK_FACTOR
			MATERIAL_BRICK:
				days *= BRICK_WORK_FACTOR
			MATERIAL_EARTH:
				days *= EARTH_WORK_FACTOR
	return days

static func get_maintenance_interval(building_type: String) -> int:
	return int(MAINTENANCE_INTERVAL_DAYS.get(building_type, MAINTENANCE_INTERVAL_DEFAULT_DAYS))

# --- Local materials (LocalMaterials; docs/LOCAL_MATERIALS.md) ---
# The kinds of wood and stone, against the plain timber and stone above: a hard kind takes longer to work and lasts longer, a soft one
# the other way, about as much either side. By what bears the walls.
const KIND_WORK: Dictionary = {"hardwood": 1.15, "softwood": 0.9, "hard_stone": 1.15, "soft_stone": 0.9}
const KIND_UPKEEP: Dictionary = {"hardwood": 1.2, "softwood": 0.9, "hard_stone": 1.2, "soft_stone": 0.9}
# Firewood against a plain timber home's: walls of whole softwood logs, and thick ones of earth.
const LOG_HOME_FUEL_FACTOR: float = 0.92
const EARTH_HOME_FUEL_FACTOR: float = 0.85
# Earth goes sooner between repairs than timber where rain falls (moisture above the first), and as long in dry country.
const EARTH_RAIN_FROM: float = 0.35
const EARTH_UPKEEP_RAIN: float = 0.75
# How readily a quake breaks each, against plain timber.
const QUAKE_HARDWOOD: float = 0.75
const QUAKE_BY_MATERIAL: Dictionary = {"timber": 1.0, "stone": 1.4, "dressed_stone": 1.25, "brick": 1.5, "earth": 1.8}
# What a family that has seen walls come down thinks of raising them again (MaterialChoice).
const QUAKE_REMEMBERED: float = 0.8
# A family with both kinds to hand leans this much to the hard.
const HARDWOOD_LEANING: float = 0.25
# Under this much standing timber for each home, families build houses of earth before they settle for huts.
const EARTH_TIMBER_A_HOME: float = 40.0

# --- Quarters (TownQuarters, QuarterLife; docs/CITY_QUARTERS.md) ---------------------------------------------------
# What a family at a livelihood makes in a year at full work on near land. Measured in fully simulated towns
# (tests/sim/vital_rates.gd, 2026-12-26), by family at work.
const QUARTER_YIELD: Dictionary = {"fields": 1750.0, "water": 1750.0, "herds": 1350.0, "woods": 1080.0, "tools": 210.0, "cloth": 280.0, "stone": 300.0, "crafts": 220.0}
const QUARTER_MAKES: Dictionary = {"fields": "food", "water": "food", "herds": "food", "woods": "wood", "tools": "tools", "cloth": "clothing", "stone": "stone_blocks", "crafts": "wares"}
# Wood used up for each piece made.
const QUARTER_WOOD_USED: Dictionary = {"tools": 2.0, "crafts": 0.5}
# The part of its families a livelihood has at work through a year (the rest build, nurse, bury or look for work).
const QUARTER_AT_WORK: float = 0.82
# Families a square kilometre of nothing but that ground keeps at full work.
const QUARTER_GROUND: Dictionary = {"fields": 10.0, "herds": 3.0, "woods": 2.5, "water": 4.0}
# The part of a load eaten by each kilometre it is hauled, by cart and by water, and the most a haul can eat.
const QUARTER_HAUL_CART: float = 0.012
const QUARTER_HAUL_WATER: float = 0.003
const QUARTER_HAUL_MOST: float = 0.9
# What a family uses in a year beyond food and fuel.
const QUARTER_TOOLS_WORN: float = 13.0
const QUARTER_CLOTH_WORN: float = 4.5
const QUARTER_WARES_USED: float = 6.0
const QUARTER_STONE_USED: float = 4.0
# What each good is worth in food before the market has its say: about a farming family's year for any family's year.
const QUARTER_WORTH: Dictionary = {"food": 1.0, "wood": 1.6, "tools": 11.5, "clothing": 6.2, "stone_blocks": 5.8, "wares": 8.7}
# How far a good the town lacks, or has too much of, changes what its makers can look for.
const QUARTER_OUTLOOK: float = 1.5
# Months of its own needs a family tries to hold, and how far a month can move a price.
const QUARTER_HOLDS_MONTHS: Dictionary = {"food": 3.0, "wood": 3.0, "tools": 2.0, "clothing": 2.0, "wares": 1.0, "stone_blocks": 1.0}
const QUARTER_PRICE_STEP: float = 0.15
const QUARTER_PRICE_RANGE: float = 6.0
# How many months of its own food a family can owe for, and how much longer for food itself: the hungry work for a
# neighbour's bread (HiredHands), and only a town without bread starves them.
const QUARTER_CREDIT_MONTHS: float = 1.5
const QUARTER_FOOD_CREDIT: float = 5.0
# A home's wood, and the part of the homeless who can raise one in a month.
const QUARTER_HOME_WOOD: float = 20.0
const QUARTER_HOMES_A_MONTH: float = 0.35
# The part of families who would change work in a month if theirs paid nothing beside the best. It falls with the
# square of the gap: few leave a trade that is only a little poorer.
const QUARTER_MOVES: float = 0.15
# Hardship an average family bears before some leave, and the part that leaves for each point beyond.
const QUARTER_BEARS: float = 4.0
const QUARTER_LEAVES: float = 0.02
# Newcomers a month to a town that lives as well as any, as a part of its families.
const QUARTER_DRAW: float = 0.008
# Homes a quarter has room for, by the town's stage: cities build upward and close together.
const QUARTER_ROOM: Dictionary = {0: 400, 1: 400, 2: 600, 3: 1500, 4: 4000, 5: 12000}
# The part of a quarter's room filled before the town asks for more ground.
const QUARTER_FULL: float = 0.85
# Couples without a home before the town asks for ground, and what marking out a quarter takes from the store.
const QUARTER_ASKED_AT: int = 3
# And families the first ground holds before anyone thinks of more: until then a couple waits for a home to be built.
const QUARTER_CORE: int = 24
# The most families the first ground holds in comfort once there are quarters. Past it, for every so many over, one a month
# moves out. It also keeps the town's day quick, since every family of the first ground is lived out in full.
const QUARTER_CORE_MOST: int = 48
# A town left to its keeper has fewer of its families lived out by name the more towns its realm has: about this many in
# all of them, and never fewer than the least. The rest are its quarters' people, who marry, work, trade, go hungry and
# rise to a name of their own by the same causes (QuarterLife, QuarterHouses).
# 220 since 2026-12-28 (was 360): fourteen towns with 25 each took half a second a day, and a realm whose towns had 12 grew as fast to year 25 (one world).
const QUARTER_CORES_IN_ALL: int = 220
# 7 since 2026-12-28 (was 12): a realm of 45 towns played on eight years from its 30th had 2% more people each year and
# a day 30% cheaper.
const QUARTER_CORE_LEAST: int = 7
const QUARTER_CORE_LEAVES: float = 6.0
# A family with its own workplace goes only where this many others in the first ground do its work.
const QUARTER_CORE_SAME: int = 4
# Days of a month over which its quarters live it.
const QUARTER_DAYS: float = 25.0
const QUARTER_COST: Dictionary = {"wood": 60, "tools": 6}
# The part of what a quarter makes that goes to the town's chest, for each whole share the compact asks, and what
# spoils of stored food in a month.
const QUARTER_DUES: float = 0.15
# Months of the old town's food its common store keeps before it feeds the hungry of the quarters.
const QUARTER_COMMONS_KEEPS: float = 2.0
const QUARTER_SPOILS: float = 0.01
# The part of a purse a family will spend on comforts in a month.
const QUARTER_SPENDS: float = 0.4
# Births against the core's chances: counted by the hundred, families lose the lucky timing single ones have.
const QUARTER_BIRTHS: float = 1.2
# How fast grown children wed and an old couple with none left at home passes on, a month.
const QUARTER_WEDS: float = 0.08
const QUARTER_WEDS_OUTSIDER: float = 0.02
const QUARTER_OLD_END: float = 0.03
# Families of note (QuarterHouses). A quarter this large brings one forward about every year and a half it has none; one
# grown rich holds so many times what its neighbours do, and never more than this part of all they hold.
const QUARTER_VOICE_FAMILIES: int = 60
const QUARTER_VOICE_CHANCE: float = 0.055
const QUARTER_RICHES: float = 8.0
const QUARTER_RICHES_MOST: float = 0.1
# The part of all it has that it gives for a house in the old town when none stands empty.
const QUARTER_HOUSE_PRICE: float = 0.25
# How far a quarter's feeling moves toward its voice's in a month.
const QUARTER_VOICE_PULL: float = 0.05
# The luck of a line's homes in a quarter, a month, and how much readier the town is to look to a name it knows.
const QUARTER_KIN_TURN: float = 0.004
const QUARTER_KIN_NAME: float = 4.0

# Troubles of size (QuarterTroubles). A quarter of QUARTER_CROWDED families has fever about one year in seven; it kills
# a few in a hundred each month it runs. Tuned so a city without laws stops growing in the tens of thousands.
const QUARTER_CROWDED: float = 300.0
const QUARTER_FEVER: float = 0.012
const QUARTER_FEVER_POWER: float = 0.6
const QUARTER_FEVER_SEASONS: Array[float] = [0.8, 1.7, 1.0, 0.5]
const QUARTER_FEVER_MONTHS: Array[int] = [2, 5]
const QUARTER_FEVER_KILLS: float = 0.03
# How much of that each falls on: the couples, small children, older ones, the grown.
const QUARTER_FEVER_AGES: Array[float] = [0.7, 1.8, 1.0, 0.6]
const QUARTER_FEVER_CAUGHT: float = 0.03
const WAY_FEVER_FROM_QUARTER: float = 1.0
const QUARTER_FIRE: float = 0.004
const QUARTER_FIRE_SEASONS: Array[float] = [0.8, 1.6, 1.2, 0.8]
const QUARTER_FIRE_MOST: float = 0.6
const QUARTER_FIRE_GOODS: float = 0.6
const QUARTER_FIRE_GREAT: float = 0.08
const QUARTER_FIRE_HARDSHIP: float = 3.0
# Fewer dead or homes lost than this, and the town talks of it no longer than any bad week.
const QUARTER_REMEMBERED: int = 8

# --- Laws (TownLaws; docs/LAWS.md) --------------------------------------------------------------------------------
# How long after one asking before another, before the same trouble is asked about again, and how long an asking waits.
const LAW_GAP_DAYS: int = 540
const LAW_SAME_DAYS: int = 1800
const LAW_WAIT_DAYS: int = 90
# What a law does in the hands of an ordinary keeper, and of none.
const LAW_KEPT: float = 0.75
const LAW_UNKEPT: float = 0.35
const LAW_KEEPER_TRUST: float = 0.5
# How far a scripted leader's or a keeper's own beliefs count against the town's wishes when a law is made, a great work
# begun or a charter sworn (TownRule.will).
# Days a fire's smoke hangs over a quarter, and days its black ground can still be seen.
const QUARTER_SMOKE_DAYS: int = 12
const QUARTER_SCAR_DAYS: int = 270
const LEADER_WILL: float = 0.4
# One who swore the founders' ways would last takes in a stranger to them only while this part would still hold to them (TownRule).
const LEADER_CREED_MARGIN: float = 0.7
# A leader takes food for the starving (a family short so many days of the month) when asking would bring less than this
# part of what they need (TownRule.get_call).
const LEADER_STARVING_DAYS: int = 7
const LEADER_ASK_ENOUGH: float = 0.25
const LAW_FELT: float = 0.8
const LAW_ROOF_STONE: float = 6.0
# Bread worth twice what the law allows: half of it is kept back.
const LAW_KEPT_BACK: float = 0.5
const LAW_KEPT_BACK_MOST: float = 0.8
const LAW_HUNGER_SHARE: float = 0.2
const LAW_DEBT_MONTHS: float = 2.0
const LAW_DEBT_SHARE: float = 0.3
const LAW_GLUT: float = 0.5
const LAW_GLUT_FAMILIES: int = 300
const LAW_GLUT_MONTHS: int = 12
const LAW_CAME_SHARE: float = 0.12
const LAW_LEFT_SHARE: float = 0.08

# --- Great works (GreatWorks; docs/LAWS.md) -----------------------------------------------------------------------
# How long before the town asks for another, and the stone in the chest that makes it ask at all.
const WORK_GAP_DAYS: int = 1440
const WORK_STONE_FIRST: float = 800.0
const WORK_FELT: float = 0.6
# How much a thing's use weighs against how people feel about it, when the families choose for themselves.
const WORK_USE: float = 0.4
const WORK_WALLS_GUARD: int = 8
const WORK_BUILDERS: Array[String] = ["mason_yard", "stonecutter", "quarry", "stoneworks", "brickworks", "woodcutter"]

# --- The living world (WorldPeoples, WorldTowns; docs/LIVING_WORLD.md) ---
# Regions to a people's homeland, how many peoples a world has, how many values one is known for, and how strongly.
const PEOPLE_REGIONS: int = 5
const PEOPLES_LEAST: int = 4
const PEOPLES_MOST: int = 12
const PEOPLE_VALUES: int = 4
const PEOPLE_LEAN: int = 3
# World units over the sea that ships still trade, and that count as one long walk for a family leaving home.
const WORLD_SEA_REACH: float = 900.0
const WORLD_WALK: float = 220.0
# How far weather moves a year's crop either way, and what a crown's poor year takes from it.
const WORLD_WEATHER: float = 0.13
const WORLD_POOR_YEAR: float = 0.08
# The most a region's climate swings its crop over a century or two, either way.
const WORLD_CLIMATE: float = 0.38
# Who leaves in a year for a greater town near by, with a good road to it.
const WORLD_CITY_DRAWS: float = 0.024
# How much further from what its people eat a town's land may be, either way, where the roads or the sea are good.
const WORLD_LANDS_APART: float = 0.25
# What a town's trades add to what it can live on, how they grow in a good year for each neighbour to sell to, and fall.
const WORLD_CRAFT_FEEDS: float = 0.5
const WORLD_CRAFT_GROWS: float = 0.012
const WORLD_CRAFT_FALLS: float = 0.04
# The part of its spare food a town sells.
const WORLD_SELLS: float = 0.7
const WORLD_GROWTH: float = 0.013
# The part of a harvest a farm town sends away before its people grow on it, and the trades at which a town owes none.
const WORLD_FARMS_OWE: float = 0.2
const WORLD_LIVES_BY_CRAFT: float = 0.3
# For each part of its food a town lacks: who dies, who leaves. Told from this much short.
const WORLD_HUNGER_KILLS: float = 0.25
const WORLD_HUNGER_MOVES: float = 0.6
const WORLD_HUNGER_TOLD: float = 0.06
# Fever's chance in a year for a town of ten thousand; the most it and a sack take.
const WORLD_FEVER: float = 0.02
const WORLD_FEVER_MOST: float = 0.18
const WORLD_SACK_MOST: float = 0.2
# The part of a town's people who leave it in an ordinary year, and how large a town must be to be heard of beyond a few
# days' walk: ten times that is heard of twice as far.
const WORLD_LEAVES: float = 0.006
const WORLD_HEARD_OF: float = 500.0
# Of those who leave, the part who find another town. The rest are on the roads.
const WORLD_FIND_A_HOME: float = 0.7
# A hungry place this small empties; after so many years, each year has this chance in a hundred that people from a
# neighbour of at least so many settle it again.
const WORLD_EMPTY_BELOW: float = 180.0
const WORLD_VILLAGE: float = 2000.0
const WORLD_GIVES_UP: float = 0.7
const WORLD_EMPTY_YEARS: int = 6
const WORLD_RESETTLE_PERCENT: int = 12
const WORLD_SENDS_FROM: float = 1500.0
# A town founded on land a crown has settled (WorldTowns.found): who comes, of the town that sends them, and the most the
# land there may one day feed.
const WORLD_FOUNDS_PART: float = 0.08
const WORLD_FOUNDS_MOST: float = 900.0
const WORLD_NEW_LAND: Array[float] = [1200.0, 9000.0]
# What the player's trade does to a far town (TradeWake): how many people it takes to give one family of a trade its living.
const WAKE_PEOPLE_A_MAKER: float = 300.0
# The part of one living, lost, at which a maker gives up; the part of all the makers' livings it takes where they are many;
# and how near to that they ask the player to stop. Then what is left of a loss a year on, and what is left of the gap, a
# year without such sales, as others take the trade up.
const WAKE_GIVES_UP: float = 0.5
const WAKE_SHARED: float = 0.05
const WAKE_ASKS_AT: float = 0.5
const WAKE_FADES: float = 0.5
const WAKE_COMES_BACK: float = 0.85
# How many families' worth of a town's trades goes with each maker, itself counted.
const WAKE_LIVE_BY_ONE: float = 2.0
const WAKE_ASKS_AGAIN_YEARS: int = 3
const WAKE_COMES_WITHIN_YEARS: int = 2
const WAKE_COME_AT_MOST: int = 2
const WAKE_COMER_SKILL: float = 0.8
const WAKE_HOLD_TRUST: float = -1.0
const WAKE_SELL_TRUST: float = 0.5
# A town taken under the player's hand (TakenTown): how many the player can live in at once, people to a family, how the
# conquered feel, what its families hold each, its own store, what stands in its old town, and how many families' beliefs
# are drawn to learn its people's.
const TAKEN_TOWNS_MOST: int = 6
const TAKEN_FAMILY: float = 3.6
const TAKEN_BOND: float = 32.0
const TAKEN_DISTRUST: float = 4.0
const TAKEN_SKILL: float = 28.0
const TAKEN_GOODS: Dictionary = {"food": 160.0, "wood": 14.0, "tools": 3.0, "clothing": 3.0, "stone_blocks": 1.0, "wares": 1.0}
const TAKEN_STORES: Dictionary = {"food": 2400, "wood": 260, "tools": 60}
const TAKEN_COMMONS: Array[String] = ["storehouse", "well", "well"]
const TAKEN_SAMPLES: int = 60
# Years before one that broke away can be taken in hand again.
const TAKEN_REMEMBERS: int = 15
# Days after a generation's end that the story of the town is offered (RealmTelling).
const TELLING_CARD_DAYS: int = 30
# Rulers (WorldCrowns): how long one reigns; how often a line dies out at a death, and a house marries in a year; the years
# of marriage that leave an heir a claim; how a crown's aims weigh, and what each belief or habit that leans to one adds.
const REIGN_YEARS: Array[int] = [8, 34]
const LINE_ENDS: float = 0.16
const WEDDING_CHANCE: float = 0.07
const WEDDING_CLAIM_YEARS: int = 5
const AIM_WEIGHTS: Dictionary = {"regain": 4.0, "claim": 3.0, "kin": 2.0, "riches": 1.0, "conquest": 1.0, "coast": 0.7, "new_land": 1.0, "quiet": 0.6}
const AIM_LEAN: float = 1.2

# --- A say in the city (CitySay; docs/LAWS.md) --------------------------------------------------------------------
# How far what a quarter pays shifts with how well it is heard, against the middle family.
const SAY_SHIFTS: float = 0.8
# A quarter heard this well feels nothing either way; what being heard, belief and hunger are worth to it, a family.
const SAY_FAIR: float = 0.4
const SAY_HEARD: float = 7.0
const SAY_BELIEF: float = 4.0
const SAY_HUNGER: float = 1.0
# How much worse one leader hears a city ten times the size.
const SAY_OUT_OF_HEARING: float = 0.25
# How far feeling moves toward that in a month, against the pull of the quarter's own voice (QUARTER_VOICE_PULL), and what one decision about it is worth.
const SAY_MOVES: float = 0.08
const SAY_FELT: float = 0.8
# Trust this far below nothing is as bitter as it matters: such families work this much slower and hold back this part of
# their dues. Trust as far above it makes them work a little harder.
const SAY_BITTER: float = 2.0
const SAY_SLACK: float = 0.15
const SAY_WILLING: float = 0.05
const SAY_WITHHELD: float = 0.5
# A quarter this bitter for so many months bars its gates; how long it waits for an answer, and how long after one ends
# before another comes.
const SAY_RISES: float = 1.2
const SAY_SOUR_MONTHS: int = 6
const SAY_WAIT_DAYS: int = 120
const SAY_QUIET_DAYS: int = 720
const SAY_COWED_DAYS: int = 2880
const SAY_KEEPS_DAYS: int = 2880
const SAY_GRANTED: float = 1.0
# The chest opened to them: so many months of their bread, and what it is worth to them.
const SAY_BREAD_MONTHS: float = 2.0
const SAY_BREAD_FELT: float = 0.7
# The guard it takes to go in, one more for every so many families; the dead, as a part of its families; the grudge.
const SAY_WATCH_LEAST: int = 6
const SAY_WATCH_FAMILIES: int = 200
const SAY_WATCH_KILLS: float = 0.004
const SAY_WATCH_FELT: float = 0.5
# How far those who sit help or hinder the keeping of a law they all feel the same about.
const SAY_ON_LAWS: float = 0.3

# --- The city's bread (CityBread; docs/LAWS.md) -------------------------------------------------------------------
const BREAD_MONTHS: float = 1.5
# What grain from abroad costs against its worth here in an ordinary year, and the most of the chest's goods a month spends.
const BREAD_ABROAD: float = 1.6
const BREAD_SPENDS: float = 0.5
# The part of its own month's food each town of the realm sends.
const BREAD_FROM_TOWNS: float = 0.1
const BREAD_BROKEN: float = 0.1
const BREAD_KEEPS_DAYS: int = 1800

# --- The realm's ties (RealmTies; docs/REALM.md) -----------------------------------------------------------------
# It may be settled from so many towns, and is asked of a realm of so many people. It holds for five years.
const TIES_TOWNS: int = 4
const TIES_ASKED: int = 50000
const TIES_KEEP_DAYS: int = 1800
# What a tie does to a town's bond in a month at most by what the town believes, beside a little for anyone.
const TIES_FELT: float = 1.2
# How many more towns a leader can look to.
const TIES_REACH: Dictionary = {"word": 0, "kin": 2, "offices": 5, "meeting": 4}
const TIES_VOTED_DUES: float = 0.7
const TIES_CLERKS_EAT: float = 0.3
# A governor's following, where its house is the leader's kin and where officers sit beside it (of 100).
const TIES_KIN_FOLLOWED: float = 15.0
const TIES_CLERKS_WATCH: float = 25.0
# What each other town's bond loses when one turns on the leader and all are kin.
const TIES_KIN_HEAR: float = 6.0
# The meeting: every three years, for what pulls the towns away by so much a month in all; answered within a season.
const TIES_MEET_DAYS: int = 1080
const TIES_ASK_LEAST: float = 0.5
const TIES_WAIT_DAYS: int = 90
const TIES_FREE_DAYS: int = 720
const TIES_BREAD_MONTHS: float = 1.0
const TIES_GRANTED: float = 5.0
const TIES_CONTENT: float = 3.0
const TIES_REFUSED: float = 8.0
const TIES_SENT_HOME: float = 0.2

# --- The market place (TownStalls; docs/LAWS.md) ----------------------------------------------------------------
# What strangers ask for goods and give for them, against what the goods are worth here in an ordinary year: the road
# and their trouble are the difference.
const STALLS_ASK: float = 1.2
const STALLS_GIVE: float = 0.8
# Food's worth of trade a month the carts would do for each person here, and the most the country round can fill
# (bread for some sixteen hundred people).
const STALLS_WORTH_EACH: float = 1.5
const STALLS_CARTS_MOST: float = 24000.0
const STALLS_TENTH: float = 0.1
# No one sells a stranger the winter's bread or wood: how many times what they like to hold homes keep back first.
const STALLS_KEEPS: Dictionary = {"food": 2.0, "wood": 3.0}
# The fair: which month of the year (0 the first), how many months of carts come to it, and what the crowd does for fever.
const STALLS_FAIR_MONTH: int = 8
const STALLS_FAIR_MONTHS: float = 6.0
const STALLS_FAIR_FEVER: float = 3.0
# Fine things from far away: the part of what homes have to spare that goes for them, the worth a family buys in a month
# when it is used to them, how fast it gets used to them, and what they do for a hard life and for how people feel.
const STALLS_FINE_SPENDS: float = 0.25
const STALLS_FINE_FULL: float = 6.0
const STALLS_FINE_GROWS: float = 0.04
const STALLS_FINE_EASE: float = 0.3
const STALLS_FINE_FELT: float = 0.02
const STALLS_FELT: float = 0.6
const STALLS_NEED: float = 0.4
const STALLS_KEEPS_DAYS: int = 1800
# A crown set on empty land: how much likelier it is to settle in a good year, and how much more it may hold.
const AIM_SETTLES: float = 2.0

# --- What is said of a town (GoodName; docs/M1_BALANCE.md, section 13) -------------------------------------------
# Out of 100. A new town is a rumour; at 35 nobody sets out for it, and each point above that is a quarter of a family a
# year, so a middling town draws six or seven, about what every town drew before, and one people tell their children of
# thirteen.
const NAME_AT_FIRST: float = 45.0
const NAME_BASE: float = 35.0
const NAME_NOBODY_COMES: float = 35.0
const NAME_FAMILIES_A_YEAR: float = 0.25
const NAME_FULL_ROADS: float = 1.4
# How a realm's draw grows with its towns: two draw a third more than one between them, sixteen three times as many.
const NAME_REALM_REACH: float = 0.4
# The part of the way it moves in a month toward what the town deserves: up slowly, down fast.
const NAME_RISES: float = 0.08
const NAME_FALLS: float = 0.33
# For each step of its families' mean trust in the leaders, up to three either way.
const NAME_TRUST: float = 7.0
const NAME_TRUST_MOST: float = 3.0
# Where every home is established; twice this where every home is prosperous (HomeLadder).
const NAME_HOMES: float = 12.0
# Where every family went short of food in the month; and a full year's third in store.
const NAME_SHORT: float = 80.0
const NAME_STORES: float = 8.0
const NAME_STORES_DAYS: float = 120.0
const NAME_SOLDIERS: float = 15.0
# Told the same month: one death of want in a town of a hundred, one family in a hundred leaving, one turned away.
const NAME_A_DEATH: float = 400.0
const NAME_A_LEAVING: float = 60.0
const NAME_A_REFUSAL: float = 1.0
# How a name bears on those who come to a city's quarters.
const NAME_MIDDLING: float = 62.0
const NAME_FACTOR_LEAST: float = 0.1
const NAME_FACTOR_MOST: float = 1.6

# --- What life is like (TownLife; docs/FAMILY_TO_WORLD.md) ---------------------------------------------------------
# Set by judgment. Answers run from -1 to 1, and count as well or hard for a family from LIFE_WELL either way.
const LIFE_WELL: float = 0.25
# The part of what families make that they bear as fair, and how heavily more than that weighs.
const LIFE_FAIR_TAKE: float = 0.3
const LIFE_TAKE: float = 1.4
# The part of what the town takes that counts as given back when its store stands open to all, and how far a month moves the habit.
const LIFE_GIVEN_BACK: float = 0.7
const LIFE_HABIT: float = 0.15
# How long a demand refused or granted is remembered, and the food days that count as put by for a bad year.
const LIFE_REMEMBERS_YEARS: int = 3
const LIFE_STORED_DAYS: float = 60.0
# A month of LIFE_HUNGRY_DAYS counts whole; what is left of it a month on; the days of eating that make a store full.
const LIFE_HUNGRY_DAYS: float = 10.0
const LIFE_FADES: float = 0.93
const LIFE_FULL_STORE_DAYS: float = 20.0
# The part of the town that must hold a belief for its opposite to be out of place, and how many more must keep to their
# own than take anyone for that to be hard.
const LIFE_MOST_HOLD: float = 0.35
const LIFE_CLOSED: float = 0.1
# What a family cares for each question it holds nothing on, beside 1 for each belief it does.
const LIFE_CARES_LEAST: float = 0.5
# Where a family finds life hard or good; hard for LIFE_LEAVES_MONTHS, it goes, from a town of LIFE_LEAVES_FROM families.
const LIFE_HARD: float = -0.25
const LIFE_GOOD: float = 0.45
const LIFE_LEAVES_MONTHS: int = 18
const LIFE_LEAVES_FROM: int = 8
# What is told of it elsewhere: points to the town's name for a whole step above the usual, and how newcomers lean.
# The usual is measured: the mean over 813 months of fairly led towns, young ones lower (worlds 562 to 569). At 0.2 every
# town was spoken ill of for being new, and had a tenth fewer people for it.
const LIFE_USUAL: float = 0.15
const LIFE_NAME: float = 25.0
const LIFE_LEANS: float = 0.6
# A town no one should call a good one: this part of its families find life hard, or one question answered so badly.
const LIFE_HARSH_PART: float = 0.33
const LIFE_HARSH: float = -0.3
const LIFE_GROUPS_SHOWN: int = 3
const LIFE_FAR_YEARS: int = 5

# --- Those who follow (WordHome) ---------------------------------------------------------------------------------
# Of the families who come to a town where everyone is glad to be, the part who come after someone they know.
const WORD_FOLLOWED: float = 0.6

# --- Ages (WorldAges, TownAges; docs/AGES.md) --------------------------------------------------------------------
# How far a way can come runs from 0 to AGE_MOST; an age begins at each of AGE_RUNGS, and is over AGE_HOLDS below it. Set by
# judgment, so that a crown changes its age once or twice in a lifetime and a free village stays at the bottom for a long time.
const AGE_MOST: float = 3.2
const AGE_RUNGS: Array[float] = [0.9, 1.6, 2.3]
const AGE_HOLDS: float = 0.25
# A place's size: nothing at AGE_LEAST_PEOPLE, and AGE_BY_SIZE more for each ten times as many.
const AGE_LEAST_PEOPLE: float = 50.0
const AGE_BY_SIZE: float = 0.6
# What a way comes to with no one practising it, what everyone practising it adds, and what a strong house does, as parts of
# what the size allows. A house counts for the most.
const AGE_UNPRACTISED: float = 0.15
const AGE_PRACTISED: float = 0.4
const AGE_HOUSE: float = 0.6
# What the generations before left: how much of it the living start from, and how fast it gathers in a year.
const AGE_ROOTS: float = 0.4
const AGE_ROOTS_GROW: float = 0.008
# Parts of the way to where it settles, gone in a year. A generation learns; two or three forget.
const AGE_LEARNS: float = 0.05
const AGE_FORGETS: float = 0.025
const AGE_SACKED: float = 0.9
const AGE_LEARNING_HELPS: float = 0.12
# How much of the difference reaches a town by a perfect road, from its own crown's towns and from others'.
const AGE_FROM_OWN: float = 0.75
const AGE_FROM_OTHERS: float = 0.45
# In the world: a town's weight in its crown is its people to this power, and a house lasts so many years.
const AGE_WEIGHT: float = 0.8
const AGE_HOUSE_YEARS: Array[int] = [35, 90]
const AGE_HOUSE_FALLS: float = 0.2
const AGE_LEAN: float = 0.35
const AGE_SAME_WAY: float = 1.5
# What it moves in the world, for each step of one: a crown's might by its arms, a town's bread by its making.
const AGE_MIGHT: float = 0.1
const AGE_YIELD: float = 0.015
# How far a town must stand from its crown to be told of as ahead or behind.
const AGE_APART: float = 0.35
# How much of what a town of the player's knows better it shows a town it deals with, and how long its family is named for it.
const AGE_SHOWS: float = 0.5
const AGE_SHOWN_YEARS: int = 30
# How far a family the player's town can name takes it past its size, where it is the best there is and the whole town does it.
const AGE_OWN_HANDS: float = 0.8
# How much sooner than a place of the world a town of the player's learns and forgets: a first age is a generation's work for
# its best town, and a way can be lost with the family who had it.
const AGE_OWN_PACE: float = 2.0
# The player's towns. How much of its crown's knowledge reaches a town at the capital's gate, and how much of that is left
# AGE_FAR_AWAY from it; how much a place it trades with shows it.
const AGE_FROM_CROWN: float = 0.8
const AGE_FAR: float = 0.4
const AGE_FAR_AWAY: float = 1500.0
const AGE_FROM_TRADE: float = 0.35
# Full practice: the part of families who are masters of a craft or an arm between them, and trade in food's worth for each
# family in a year.
const AGE_CRAFT_PART: float = 0.25
const AGE_ARMS_PART: float = 0.3
const AGE_TRADE_FULL: float = 60.0
# A family this good at a thing is known for it.
const AGE_CARRIES_FROM: float = 0.15
# What each step does in the town.
const AGE_OUTPUT: float = 0.04
const AGE_TEACHES: float = 0.08
const AGE_TRADERS: float = 0.07
const AGE_STEADIES: float = 0.04

# --- Who plans the town (WhoPlans, FoundingStakes; docs/BUILD_THE_TOWN.md) ---
# The town's way, from independent (-1) to planned (1): where the founding sets it, and what moves it.
const PLAN_WAY_FROM: float = 0.5
const PLAN_WAY_SITE: float = 0.015
const PLAN_HANDOVER: float = 0.4
const PLAN_HANDOVER_TRUST: float = 0.3
# What each way teaches (LivedBy): from three quarters of PLAN_LIVED where the town's way is only what the founding set, to
# all of it at either end. About what one law teaches, so a belief takes five or six good years.
const PLAN_LIVED: float = 1.5
const PLAN_FELT: Dictionary = {
	"player": {"deferential": 0.35, "lawful": 0.35, "communal_labor": 0.2, "self_governing": -0.35, "free_spirited": -0.25},
	"families": {"self_governing": 0.35, "free_spirited": 0.25, "self_reliant": 0.3, "deferential": -0.35},
}
# What the founding's shape teaches; how it draws those who look for ground after (HomeSites), in tiles of walk a tile; how
# long the village waits to hear who plans it.
const PLAN_SHAPE_FELT: Dictionary = {
	"heart": {"close_knit": 0.25, "communal_labor": 0.15, "private_holdings": -0.15},
	"work": {"private_holdings": 0.25, "self_reliant": 0.15, "close_knit": -0.15},
}
const PLAN_SHAPE_PULL: float = 0.5
const PLAN_VILLAGE_DAYS: int = 30
# Seconds a day at 1x where the player plans: in the founding camp, then to the end of the first winter.
const PLAN_DAY_SECONDS_CAMP: float = 5.0
const PLAN_DAY_SECONDS_FIRST_YEAR: float = 3.0
# A stake: what a place marked for a trade adds to taking it up; how much worse than its own choice, in tiles of walk, a
# family feels, and won't take; what its beliefs do to that; and how long it waits for an answer.
const STAKE_PULL: float = 1.5
# How far from the stockpile, in tiles, a family looks for a spot for its home to ask the planning player about.
const PLANNED_HOMES_REACH: float = 10.0
const STAKE_POOR: float = 6.0
const STAKE_REFUSED: float = 14.0
const STAKE_PATIENCE: float = 0.2
const STAKE_POOR_TRUST: float = 0.25
const STAKE_ASK_DAYS: int = 6
const STAKE_ASK_DAYS_HEADSTRONG: int = 4
# A field, a net or a fold: six days' silence each cost a silent planner's town its first harvest.
const STAKE_ASK_DAYS_FOOD: int = 2
# Quarrels over ground (GroundQuarrels): the first day one may come, how long one waits for an answer, the rest after one,
# the most in a year, how long what happened is news enough to quarrel over, and how far an answer moves the town's way. The
# food that makes ground good or pays for it, and what a family keeps back while it owes some; trust when it goes a family's way or is paid for, when it goes hard against
# one, and among onlookers. A giver found: how far off, and how many days more. What a founders' quarrel weighs between
# their lines for good, beside QUARREL_TRADE and the others.
const GROUND_QUARREL_FROM: int = 10
const GROUND_QUARREL_DAYS: int = 10
const GROUND_QUARREL_REST: int = 60
const GROUND_QUARRELS_A_YEAR: int = 2
const GROUND_QUARREL_NEWS: int = 30
const PLAN_WAY_QUARREL: float = 0.1
const GROUND_FOOD: int = 20
const GROUND_FOOD_KEPT: int = 10
const GROUND_TRUST: float = 0.5
const GROUND_TRUST_HARD: float = 1.0
const GROUND_TRUST_OTHERS: float = 0.2
const GROUND_GIVER_TILES: int = 3
const GROUND_GIVER_DAYS: int = 14
const QUARREL_GROUND: float = 0.8
# Bargains (Bargains, docs/BARGAINS.md): how many families answer an ask by name, of how many looked at; how long their
# answers stand; the most struck in how many days; what a plain ask is worth to a family (times how it heeds you), how far
# past that it will go for a price, and for double; the prices; how long you have to pay a promise, how long a bargain binds
# and a broken word is remembered; the own food, in days, under which a larder is thin; and trust.
const BARGAIN_ANSWERS: int = 3
const BARGAIN_LOOKED_AT: int = 8
const BARGAIN_TABLE_DAYS: int = 10
const BARGAINS_A_SEASON: int = 3
const BARGAIN_SEASON: int = 90
const BARGAIN_HEEDS: float = 2.0
const BARGAIN_PRICE_REACH: float = 4.0
const BARGAIN_DOUBLE_REACH: float = 8.0
const BARGAIN_FOOD: int = 15
const BARGAIN_WOOD: int = 12
const BARGAIN_PROMISE_DAYS: int = 60
const BARGAIN_BOUND_DAYS: int = 360
const BARGAIN_BROKEN_DAYS: int = 360
const BARGAIN_THIN_DAYS: float = 20.0
const BARGAIN_WEIGHT: float = 20.0
const BARGAIN_KEPT_TRUST: float = 0.25
const BARGAIN_BROKEN_TRUST: float = 1.5
const BARGAIN_BROKEN_TRUST_OTHERS: float = 0.2
# What is done for one family (FamilyFavours, docs/FAMILIES_IN_PLAY.md): how long, how many and how small the causes of its
# trust are kept and shown; the feeling from which a family is glad of a favour to another, or minds it, and the trust that
# moves; days between honours; trust for a house or a workplace given; and how long a family works a place of the town's
# before it wants it for its own, the beliefs that make it want to, and how strongly held in all. Judgment, not measured.
const TRUST_LOG_DAYS: int = 360
const TRUST_LOG_KEPT: int = 10
const TRUST_LOG_SHOWN: float = 0.1
const FAVOUR_FRIEND_AT: int = 2
const FAVOUR_RIVAL_AT: int = 2
const FAVOUR_GLAD: float = 0.2
const FAVOUR_MINDED: float = 0.3
const HONOUR_EVERY_DAYS: int = 90
const FAVOUR_HOUSE_TRUST: float = 0.5
const FAVOUR_PLACE_TRUST: float = 1.0
const OWN_PLACE_DAYS: int = 180
const OWN_PLACE_VALUES: Array[String] = ["private_holdings", "landholding", "self_reliant", "acquisitive"]
const OWN_PLACE_PRIZED: int = 2
# Who lives beside whom (NextDoor): how near, in tiles, and how many of the nearest count; how far two families' ways must
# agree, or not, to matter (likeness runs from -1 to 1), and what a clash of firm beliefs takes from it; the months between
# steps, and how far living side by side alone takes a tie; and what a neighbour weighs in the choice of ground, in tiles.
const NEXT_DOOR_TILES: int = 4
const NEXT_DOOR_MOST: int = 3
const NEXT_DOOR_AGREE: float = 0.6
const NEXT_DOOR_CLASH: float = 0.5
const NEXT_DOOR_MONTHS: int = 3
const NEXT_DOOR_CLOSEST: int = 2
const NEXT_DOOR_SITE: float = 1.5
# What a family the player housed thinks of them each season for the neighbours it was given, and for how many seasons.
const NEXT_DOOR_TRUST: float = 0.15
const NEXT_DOOR_SEASONS: int = 4
# The player builds (FounderBuilds, docs/FOUNDER_BUILDS.md): what a proper place is worth to a family over hand work, and how much more
# where it does the same work by hand already; how much of
# its first wish it gives up for one that stands ready; what a tile of walk weighs; how it takes each of the terms, and which
# beliefs move that; the town's part and the heavy part over what the compact asks, and the most it may come to; how long a
# first year is free; what a heavy part wears away in a month and buying one's place mends; and how long a family asks for a
# place or a home before it makes do: for work that feeds, for the self-governing, and for the rest. Long enough to answer at
# 10x: at three days (2026-12-31) the families had built half the town themselves before the player could speak.
const BUILDER_PROPER: float = 1.5
const BUILDER_SAME_TRADE: float = 2.5
const BUILDER_GIVES: float = 3.0
const BUILDER_FAR: float = 0.05
const BUILDER_TERMS_WELCOME: Dictionary = {"free": 1.5, "share": 0.0, "heavy": -1.5, "buy": 0.5}
const BUILDER_TERMS_LEANS: Dictionary = {
	"heavy": {"common_stores": 0.6, "sharing": 0.4, "communal_labor": 0.4, "deferential": 0.4, "private_holdings": -0.4, "self_governing": -0.4},
	"buy": {"private_holdings": 0.5, "acquisitive": 0.5, "landholding": 0.5, "self_reliant": 0.3, "common_stores": -0.4, "egalitarian": -0.2},
}
const BUILDER_PART: float = 0.15
const BUILDER_HEAVY_PART: float = 0.3
const BUILDER_MOST: float = 0.95
const BUILDER_FREE_DAYS: int = 360
const BUILDER_HEAVY_WEARS: float = 0.1
const BUILDER_BOUGHT_TRUST: float = 0.3
const BUILDER_ASK_DAYS_FOOD: int = 12
const BUILDER_ASK_DAYS_HEADSTRONG: int = 15
const BUILDER_ASK_DAYS: int = 30
# How long nothing is built before families draw on the store for their own places again, as where they plan the town; and the
# families a year that set out for each empty house with a workplace standing ready (the most counted), by the terms offered,
# where the town has a middling name. At 6 and 4 (2026-12-31, used worlds) a builder who kept houses ready went from 22 people
# to 118 in two years, more than twice the families' own town: a boom, not a settlement growing.
const BUILDER_LEFT_DAYS: int = 40
# Pay for hands (FounderBuilds.pays): what the town gives a family for a day's spare hours on its sites, and the days of food
# below which the store stops paying.
# With this many tools in store, workshops leave a house's wood for a family that has no roof.
const BUILDER_TOOLS_ENOUGH: int = 10
const BUILDER_PAY: int = 1
const BUILDER_PAY_KEEPS: float = 10.0
const BUILDER_DRAWS: float = 3.0
const BUILDER_DRAWS_MOST: int = 3
const BUILDER_TERMS_DRAW: Dictionary = {"free": 1.6, "share": 1.0, "heavy": 0.5, "buy": 1.0}
# Marks before building where families plan (GroundMarks): how long one stands, the most at once, the first day; the food
# that has neighbours raise it and the part of the work left; how many tiles nearer a move must bring it to be worth asking,
# how much worse ground it moves to for nothing and for food; and trust.
const MARK_DAYS: int = 6
const MARKS_AT_ONCE: int = 3
const MARKS_FROM: int = 5
const MARK_HELP_FOOD: int = 10
const MARK_HELP_WORK: float = 0.5
const MARK_MOVE_TILES: float = 4.0
const MARK_MOVE_FREE: float = 5.0
const MARK_MOVE_PAID: float = 14.0
const MARK_MOVE_FOOD: int = 10
const MARK_TRUST: float = 0.3

# --- Perils (TroubledCountry, Perils; docs/PERILS.md) ---
# How lawless a country is, 0 to 1: a crown's own land, land two crowns dispute, land nobody holds; and what adds to it.
const PERIL_LAW: Dictionary = {"crown": 0.1, "contested": 0.6, "unclaimed": 0.5, "border": 0.2, "lonely": 0.15, "hides": 0.15}
# A watch post kept in the town takes this part of the lawlessness round it away.
const PERIL_WATCH: float = 0.15
# The years' runs (-1 to 1): how long a wave of like years is, and how much of a year it settles.
const PERIL_WAVE_YEARS: Vector2 = Vector2(6.0, 13.0)
const PERIL_WAVE: float = 0.5
# Where a run becomes a season out of the ordinary. The rain's bounds move with how wet the land is.
const PERIL_RAIN_AT: float = 0.62
const PERIL_LAND_TELLS: float = 0.8
const PERIL_KIND_RAIN: float = 0.2
const PERIL_COLD_AT: float = 0.5
const PERIL_WARM_SPARES: float = 0.8
const PERIL_FROST_AT: float = 0.6
const PERIL_FLOOD_AT: float = 0.7
const PERIL_STORMS_AT: float = 0.5
const PERIL_COAST_STORMS: float = 0.4
const PERIL_KIND_AT: float = 0.35
# In a drought, the odds in 100 that wooded country burns.
const PERIL_SPARK: int = 35
# What each season adds to the country's hunger, or takes from it, and what a fire adds. It is never under 0 or over the most.
const PERIL_WANT: Dictionary = {"drought": 0.6, "wet_summer": 0.45, "storms": 0.4, "late_frost": 0.3, "flood": 0.4, "hard_winter": 0.35, "fair": -0.1, "kind_summer": -0.45, "golden_autumn": -0.25, "early_spring": -0.2, "mild_winter": -0.15}
const PERIL_FIRE_WANT: float = 0.15
const PERIL_WANT_MOST: float = 2.0
# The fewest a band holds together with, and the most.
const PERIL_BAND_LEAST: int = 3
const PERIL_BAND_MOST: int = 14
# How long a band is heard of before it moves on anyone, and before it comes once it has chosen.
const PERIL_HEARD_DAYS: int = 30
# How much of a town's stores can be got at, by the way to it.
const PERIL_WAY: Dictionary = {"crossroads": 1.0, "road": 0.8, "river": 0.6}
const PERIL_NO_WAY: float = 0.4

# The world's moving weather (WorldWeather). Spells born each year, how far they reach and go in a year (world units: a market town
# is within 260), what is left of one at each year of its age, and at each range it crosses (relief over SPELL_RANGE).
const SPELLS_BORN: Dictionary = {"rain": 6, "cold": 4, "wind": 3}
const SPELL_REACH: Vector2 = Vector2(550.0, 1250.0)
const SPELL_PACE: Vector2 = Vector2(350.0, 800.0)
const SPELL_AGES: Array[float] = [0.75, 1.0, 0.8, 0.5]
const SPELL_RANGE: float = 0.4
const SPELL_CROSSES: float = 0.75
# A place's own luck beside the spells, and how far apart two places must be to have a luck of their own.
const SPELL_OWN: float = 0.45
const SPELL_OWN_SIDE: float = 300.0
# How strong a spell must promise to be for word of it to go round.
const SPELL_HEARD: float = 0.4
# Years between turnings, and how hard one dries wet country and wets dry.
const TURNING_YEARS: Vector2i = Vector2i(9, 15)
const TURNING: float = 1.6

# --- The plates (RestlessGround) ---
# How long a stretch of edge is, the years it holds at a full pace, and how hard each kind lets go.
const FAULT_LONG: float = 260.0
const FAULT_YEARS: Vector2 = Vector2(40.0, 160.0)
const FAULT_KINDS: Dictionary = {"collides": 1.0, "under_land": 1.3, "arc": 1.2, "slides": 0.9, "rift": 0.6, "ridge": 0.3}
# How far a shock of strength 1 is felt, what is only a tremor and what does harm, and how long before the ground mutters.
const QUAKE_REACH: float = 170.0
const TREMOR_FELT: float = 0.15
const QUAKE_FELT: float = 0.6
const TREMOR_BEFORE: int = 3
# How strong a shock under the sea must be to send a wave, and how far it goes.
const WAVE_FROM: float = 1.8
const WAVE_REACH: float = 800.0
# The part of the stretches with a fire mountain, how far from the edge it stands, how many stand alone, and how near one another.
const FIRE_MOUNTAINS: Dictionary = {"under_land": 0.4, "arc": 0.6, "rift": 0.25}
const FIRE_FROM_EDGE: float = 260.0
const FIRE_ALONE: int = 3
const FIRE_APART: float = 200.0
const FIRE_YEARS: Vector2 = Vector2(60.0, 400.0)
const ERUPTION_NEAR: float = 140.0
const ASH_REACH: float = 450.0
const ASH_FELT: float = 0.3
# --- Living worlds (FireMountains, OreCountry; WorldMaker.LIVING) ---
# A cone's foot in terrain cells (7 of the world's units each), the part of them that may still wake, how much of its foot an island's
# shore takes, and how near the poles none stand.
const FIRE_CONE: Vector2 = Vector2(6.0, 9.5)
const FIRE_AWAKE: float = 0.5
const FIRE_ISLAND: float = 0.9
const FIRE_FROM_POLES: float = 0.1
# The black ground: the part of it that is good farmland at its best, how far past the foot it goes, and what is left of it round a cold one.
const FIRE_SOIL: float = 0.72
const FIRE_SOIL_REACH: float = 75.0
const FIRE_SOIL_OLD: float = 0.7
# How far past a cone's foot copper lies, and how far from each kind of edge copper and tin do; how much farther a site's survey looks, in
# town tiles, so that neighbours read the same.
const ORE_BY_FIRE: float = 180.0
const ORE_BY_EDGE: Dictionary = {"copper": {"under_land": 340.0, "arc": 290.0}, "tin": {"collides": 310.0, "rift": 290.0}}
const ORE_LOOKS_ROUND: float = 400.0
# How much a great eruption chills the next year everywhere.
const VEIL: float = 0.45
# What each adds to the country's hunger for each step it is felt.
const PERIL_SHOCKS: Dictionary = {"tremor": 0.0, "quake": 0.25, "wave": 0.3, "eruption": 0.35, "ash": 0.3}
# How many years of the world are read off for a town when it is founded, and again as often as those run out.
const PERIL_YEARS: int = 60
# In 100, that a band which lives off a town comes for its stores in a month.
const PERIL_COMES: int = 30
# The days after a raid before another comes.
const PERIL_RESTS: int = 180

# --- Robbery as a trade (Robbery). Pay is in honest livings: 1 is what a fair year gives ---
# How much grain, got at each year by one robber, is a living (about what one eats); the most livings one can carry off; what a beating costs, and the law
# where it is whole; and how much each guard counts against a robber.
const ROB_LIVING: float = 400.0
const ROB_CARRIES: float = 4.0
const ROB_BEATEN: float = 0.8
const ROB_LAW_TAKES: float = 1.0
const ROB_GUARD_TELLS: float = 1.5
# What the country's hunger (0 to 2), all the towns near by failing, and a war take from an honest living, and the least it is worth.
const ROB_WANT: float = 0.45
const ROB_FAILING: float = 0.2
const ROB_WAR: float = 0.25
const ROB_HONEST_LEAST: float = 0.1
# Hungry folk rather than outlaws where hunger has taken this much of it; and how lawless a country is worth saying so.
const ROB_HUNGRY: float = 0.25
const ROB_LAWLESS: float = 0.4
# Who would rob for a living more than the honest one: round one town, and for each other near by. The most one place holds.
const ROB_FOLK: Vector2 = Vector2(8.0, 5.0)
const ROB_MOST: int = 30
# The part of the difference that comes, or leaves, each month.
const ROB_COME: float = 0.4
const ROB_LEAVE: float = 0.4
# Another town as a robber sees it: grain to be got at for each of its people, more in a port; its guard by tier; a capital's.
const ROB_HEAD: float = 5.0
const ROB_PORT: float = 1.4
const ROB_GUARDS: Dictionary = {1: 3, 2: 14, 3: 60, 4: 150}
const ROB_CAPITAL: float = 1.5
# Under this much of an honest living the player is told that times are hard. How many lines of its log a played game keeps.
const ROB_HARD_TIMES: float = 0.75
const PERIL_LOG_KEPT: int = 60
# Guards under this many are tried, to tell the player what would put robbers off.
const ROB_GUARD_SOUGHT: int = 16

# --- What the ground does to a town (TownShocks). Each for a shock of strength 1; they run to 3 ---
# The part of the buildings harmed, what a workplace loses of its upkeep, and the part of the stores spoiled.
const SHOCK_BREAKS: Dictionary = {"quake": 0.14, "wave": 0.1, "eruption": 0.1}
const SHOCK_WEAR: int = 60
const SHOCK_SPOILS: Dictionary = {"quake": 0.03, "wave": 0.1, "eruption": 0.05}
# Whether someone in a harmed home is hurt, and badly.
const SHOCK_HURTS: float = 0.2
const SHOCK_SEVERE: float = 0.15
# Ash: what it costs the season's crops, the least it leaves, and what it gives the fields after, for how many seasons.
const ASH_SMOTHERS: float = 0.2
const ASH_SMOTHERS_MOST: float = 0.5
const ASH_FEEDS: float = 0.1
const ASH_FEEDS_SEASONS: int = 8
# How far a wildfire runs, in tiles.
const WILDFIRE_REACH: int = 6
# Wood to mend each broken workplace and home, and the days the town may still decide it, and that it is news.
const SHOCK_MEND_WORK: int = 6
const SHOCK_MEND_HOME: int = 4
const SHOCK_ANSWER_DAYS: int = 60
const SHOCK_CARD_DAYS: int = 20

# --- Far towns and crowns under the world's weather (WorldWeather) ---
# What weather costs a fair year, on the scale of WorldWeather.get_crop; the part of a crown's towns that must fail, or do well, for
# the nation to call it a bad year or a good one; and how near the middle the rain must be to do well.
const CROP_FAIR: float = 0.33
const CROWN_FAILS: float = 0.5
const CROWN_KIND: float = 0.7
const CROWN_KIND_RAIN: float = 0.3

# --- What a far town's people care for (PeopleWants; docs/FAMILY_TO_WORLD.md, FW5) ---
# How much more a town pays for a good its people like, and less for one they spurn, when all of them hold the value
# strongly; and the least and most their feelings can make of a price. Below the least worth saying, the page is silent.
const WANTS_LIKED: float = 0.5
const WANTS_SPURNED: float = 0.4
const WANTS_LEAST: float = 0.5
const WANTS_MOST: float = 1.75
const WANTS_WORTH_SAYING: int = 10
# How many of its values and of its goods a town's card names.
const WANTS_TOLD: int = 2
const WANTS_GOODS_TOLD: int = 5

# --- What the town sells (TownExports; docs/FAMILY_TO_WORLD.md, FW4) ---
# The part of a year's sales, by worth, one good must be for two years running before other towns know this one for it;
# how practised a family must be to count among its makers; and how many goods, and reasons for each, the card gives.
const EXPORTS_KNOWN_PART: float = 0.3
const EXPORTS_MAKER_CRAFT: float = 0.1
const EXPORTS_TOLD: int = 3
const EXPORTS_REASONS: int = 2

# --- Ground the player marks out (MarkedLand) ---
# The fewest tiles of woods anyone notices, how near a building of the town they must be (and for those who work in them, their own
# workplace), and the days before a family answers the same way again. Judgment, not measured.
const MARKED_LAND_FEWEST: int = 9
const MARKED_LAND_REACH: int = 12
const MARKED_LAND_DAYS: int = 90

# --- Sending for a family (SentFor) ---
# The price in days of the whole town's food, and the least it can be; the days on the road; how long the same three are known, which
# is also how often one may be sent for; and the trust it comes with. Judgment, not measured.
const SENT_FOR_DAYS: float = 12.0
const SENT_FOR_LEAST: int = 80
const SENT_FOR_ROAD: int = 20
const SENT_FOR_ROUND: int = 90
const SENT_FOR_TRUST: float = 1.0
