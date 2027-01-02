# The docs, and which to believe

Start with the first table. If two docs disagree, the higher table wins; within the direction table, `GAME_VISION.md` wins. Where a doc and the code disagree about what exists, the code is right: fix the doc.

**"Off by default" in a system's doc means off in a bare test town.** Every town founded in the game turns the whole world on (`scripts/domain/whole_world.gd`), so what is called built there is in play unless the doc says it is a trial or a candidate.

`python scripts/dev/check_docs.py` says when a doc is missing from this page or a path is broken. A doc that is finished or replaced moves to [archive](archive/README.md), unless game code cites it; then it stays, under "Records".

## Direction: what we're making, and what's next

| Doc | What it settles |
|---|---|
| [GAME_VISION.md](GAME_VISION.md) | What the game is. The owner's; wins on conflict |
| [FAMILY_TO_WORLD.md](FAMILY_TO_WORLD.md) | The direction now: what a family does reaches the world and comes back |
| [MASTER_ROADMAP.md](MASTER_ROADMAP.md) | The order of work, FW1 to FW8 |
| [DEFINITION_OF_DONE.md](DEFINITION_OF_DONE.md) | What must be true at 1.0 |
| [HANDOFF.md](HANDOFF.md) | What is true today, and what waits for the owner |
| [BACKLOG.md](BACKLOG.md) | Every known fault, gap, missing measure and unbuilt idea; where a long session takes its work |
| [CITIES_DIRECTION.md](CITIES_DIRECTION.md) | Who builds and who decides |
| [BARGAINS.md](BARGAINS.md) | What families want for doing what you ask, and the spots they mark and explain before they build |
| [FOUNDER_BUILDS.md](FOUNDER_BUILDS.md) | The player builds workplaces and houses, families take them up on the terms offered. The main way to start since 2027-01-01, on `feature/know-the-families` until the owner has played it. Rules, results, blind plays |
| [FAMILIES_IN_PLAY.md](FAMILIES_IN_PLAY.md) | Knowing a family and moving it: what other games do and what players said, a family's page, asking, honours, a house by name, neighbours |
| [BUILD_THE_TOWN.md](BUILD_THE_TOWN.md) | Who plans the town, chosen at the founding: what each way does to its culture, and the quarrels it brings |
| [FAMILIES_LEAD_PLAY.md](FAMILIES_LEAD_PLAY.md) | The rhythm of play: petitions, councils, policies |
| [household_simulation_philosophy.md](household_simulation_philosophy.md) | Why families, not workers |

## How to work

| Doc | For |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Where everything lives in the code |
| [TESTING.md](TESTING.md) | Every test, measure and screenshot script |
| [PLAYSTYLES.md](PLAYSTYLES.md) | The scripted players the measures use |
| [SCREEN_QUESTIONS.md](SCREEN_QUESTIONS.md) | Asking a blind player, at random, what the screen should have told them, and marking it against the save |
| [STRANGERS_PLAY.md](STRANGERS_PLAY.md) | How to run an hour with someone who has never seen the game (FW6) |
| [SAVED_GAMES.md](SAVED_GAMES.md) | What a save holds, and how not to break one |
| [RESEARCH_QUESTIONS.md](RESEARCH_QUESTIONS.md) | Historical numbers the game still guesses |
| [FAILED_EXPERIMENTS.md](FAILED_EXPERIMENTS.md) | What was tried and didn't work |

## What the player sees and is asked

| Doc | About |
|---|---|
| [DECISION_CARDS.md](DECISION_CARDS.md) | Every question the game puts to the player, and which are real choices |
| [PERILS.md](PERILS.md) | The world's weather, its plates, and robbers by risk and reward: when trouble comes to a town, and why |
| [LOCAL_MATERIALS.md](LOCAL_MATERIALS.md) | The woods, rock and earth of each land, and what building with each is like |
| [TOWN_UI.md](TOWN_UI.md) | The town's pages and panels |
| [MENU_REVIEW.md](MENU_REVIEW.md) | The menus, and the evening before |
| [OPENING_PLAYTEST.md](OPENING_PLAYTEST.md) | The owner's first playtest, and what was built from it |
| [TOWN_MAP.md](TOWN_MAP.md), [REGIONAL_MAP.md](REGIONAL_MAP.md), [WORLD_MAP.md](WORLD_MAP.md) | The three maps |

## The systems

| Doc | About |
|---|---|
| **Families** | |
| [HOUSEHOLD_LIFECYCLE_SUCCESSION_MODEL.md](HOUSEHOLD_LIFECYCLE_SUCCESSION_MODEL.md) | Birth, marriage, age and who inherits the work |
| [HOUSEHOLD_SOCIAL_MODEL.md](HOUSEHOLD_SOCIAL_MODEL.md) | Memory, ties, help and grudges |
| [HOUSEHOLD_SELF_SUFFICIENCY.md](HOUSEHOLD_SELF_SUFFICIENCY.md) | Larders, second work and skill |
| [WORK_TO_NEED.md](WORK_TO_NEED.md) | Families work as hard as they need |
| [HOME_SITES.md](HOME_SITES.md) | Where families build their homes |
| [FAMILY_INFLUENCE_PROTOTYPE.md](FAMILY_INFLUENCE_PROTOTYPE.md) | How families take up work and land by themselves |
| [AUTONOMOUS_OCCUPATIONS.md](AUTONOMOUS_OCCUPATIONS.md), [OCCUPATION_RECONSIDERATION.md](OCCUPATION_RECONSIDERATION.md) | How they choose work, and change it |
| **Culture and leading** | |
| [CULTURE_AND_VALUES_MODEL.md](CULTURE_AND_VALUES_MODEL.md) | What families believe, and how it changes |
| [GUIDING_WISDOM.md](GUIDING_WISDOM.md), [COMMUNITY_PRIORITIES.md](COMMUNITY_PRIORITIES.md) | What the player teaches, and puts first |
| [EMERGENT_RECOGNITION_AND_LEADERSHIP.md](EMERGENT_RECOGNITION_AND_LEADERSHIP.md), [FOUNDING_AND_LEADERSHIP.md](FOUNDING_AND_LEADERSHIP.md) | Who is respected, and what founding decides |
| [LAWS.md](LAWS.md) | Troubles, laws, great works, inheritance and debts |
| [MONUMENTS.md](MONUMENTS.md), [LAND_WAYS.md](LAND_WAYS.md) | What a town remembers in stone; how families see the land |
| **Work and goods** | |
| [PRODUCTION_LINES_AS_BUILT.md](PRODUCTION_LINES_AS_BUILT.md) | The product lines and their buildings, as they are |
| [PRODUCTION_LINES_MAP.md](PRODUCTION_LINES_MAP.md), [PRODUCTION_LINES_MATERIALS.md](PRODUCTION_LINES_MATERIALS.md) | The design they came from, unbuilt lines included |
| [INDUSTRIES.md](INDUSTRIES.md), [TOOLS_LINE_BRIEF.md](TOOLS_LINE_BRIEF.md) | Cloth and pottery; ore, iron and tools |
| [FAMILY_WORK_PROPOSAL.md](FAMILY_WORK_PROPOSAL.md), [TOWN_TRADES_PROPOSAL.md](TOWN_TRADES_PROPOSAL.md), [MASTERS_AND_WAYS.md](MASTERS_AND_WAYS.md) | Second crafts, the town's order, masters |
| [COMMISSIONING_BRIEF.md](COMMISSIONING_BRIEF.md), [TOWN_BUILDING_MODEL.md](TOWN_BUILDING_MODEL.md) | What the town commissions; how anything gets built |
| **Money and trade** | |
| [ECONOMY_MODEL.md](ECONOMY_MODEL.md) | The owner's decisions on money |
| [MARKET_MODEL.md](MARKET_MODEL.md), [COINS_AND_NATIONS.md](COINS_AND_NATIONS.md) | The market day; coin and trade inside a nation |
| [PROPERTY_AND_COMMUNAL_RESOURCES.md](PROPERTY_AND_COMMUNAL_RESOURCES.md), [TAX_AND_RELEASE.md](TAX_AND_RELEASE.md) | What is the town's and what is a family's |
| **Growth, war and the world** | |
| [SETTLEMENT_GROWTH_SCALE_MODEL.md](SETTLEMENT_GROWTH_SCALE_MODEL.md), [SIMULATION_SCALE_MODEL.md](SIMULATION_SCALE_MODEL.md) | What each stage of a town means; what is simulated at each size (partly replaced) |
| [CITY_QUARTERS.md](CITY_QUARTERS.md), [MAP_SCALE_ARCHITECTURE.md](MAP_SCALE_ARCHITECTURE.md) | How a town becomes a city; how the maps relate |
| [WARFARE_AND_CONFLICT_MODEL.md](WARFARE_AND_CONFLICT_MODEL.md), [MILITARY_UNITS_AND_BATTLES_PROPOSAL.md](MILITARY_UNITS_AND_BATTLES_PROPOSAL.md) | War: the owner's decisions; units and battles as built |
| [REALM.md](REALM.md), [LIVING_WORLD.md](LIVING_WORLD.md), [AGES.md](AGES.md) | Many towns and their keepers; other towns; kingdoms through the ages |

## Records: why it is the way it is

Evidence and finished plans that game code cites. Read one when you need its reasons, not for what to do next.

| Doc | What it recorded |
|---|---|
| [M1_BALANCE.md](M1_BALANCE.md) | The balance measures; section 14 is the newest |
| [FIRST_YEAR.md](FIRST_YEAR.md), [MIDDLE_YEARS.md](MIDDLE_YEARS.md), [HUNGRY_FAMILIES.md](HUNGRY_FAMILIES.md) | Why towns starved or fell, and what changed |
| [PLAYER_AUTHORITY_INVESTIGATION.md](PLAYER_AUTHORITY_INVESTIGATION.md), [WORKPLACE_CHOICE_INVESTIGATION.md](WORKPLACE_CHOICE_INVESTIGATION.md) | Two investigations, since built on |
| [ECONOMIC_FOUNDATIONS_ROADMAP.md](ECONOMIC_FOUNDATIONS_ROADMAP.md), [ECONOMIC_FOUNDATIONS_TEST_PLAN.md](ECONOMIC_FOUNDATIONS_TEST_PLAN.md) | Woods, fuel, stone, ledger and market, S1 to S9; the invariants still hold |
| [FIRST_STAGE_LOOP.md](FIRST_STAGE_LOOP.md), [IMPLEMENTATION_ROADMAP.md](IMPLEMENTATION_ROADMAP.md) | The plans up to the first village |

Folders: `economic_foundations/`, `phase1/`, `phase2/`, `player_agency/` and `market/` hold those sprints' reports; `sprint/` the autonomous sprints; `agent-runs/` the local models' runs; `media/` pictures.
