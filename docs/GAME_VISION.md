# Game Vision

Owner-confirmed direction for objectives, pace, and player experience (2026-10-19; scale, map and land added 2026-11-07; rewritten for the cities direction 2026-12-12, `docs/CITIES_DIRECTION.md`; the link from a family to the world added 2026-12-29, `docs/FAMILY_TO_WORLD.md`). This sits above the system models in `docs/`: when a model or sprint conflicts with this document, this document wins unless the owner changes it. It complements `docs/household_simulation_philosophy.md` (how the simulation works) and `docs/archive/PROJECT_OWNER_QUESTIONS.md` (prototype-level answers).

## The Game In One Page

Owner-confirmed description (2026-10-19), revised 2026-12-12 (`docs/CITIES_DIRECTION.md`): families build everything, and the player decides on culture, markets and the military. The settlement builder of 2026-11-16 is retired. Since 2026-12-30 the player chooses at the founding who plans the town, themselves or its families (owner; `docs/BUILD_THE_TOWN.md`, not built yet).

**You lead a settlement of a handful of families on unclaimed frontier land, at the edge of a world that already has kingdoms in it.** You never play a person. At the founding you decide who plans the town: you choose the ground its families build on, or they choose it themselves; later you do so only while the village still leaves it to you, and never in a town grown past that. The families build their homes, work and the commons the town commissions; you decide what the town commissions and opens, what it trades, what it values and how it defends itself. They bring you petitions, each season's council sets the town's course, and they grow when the town meets their needs. Over generations, those families become a village, a town, a nation, and possibly the power that dominates the map. They do it by growing, trading, fighting, and believing things you only partly control. Underneath everything, how people live shapes their economy, and their economy shapes how they live.

**What a family does can reach the far side of the map, and come back to its door** (owner, 2026-12-29). Goods, people and beliefs travel the same roads, and places keep what was done to them.

- **Founding:** six named families in temporary shelter. Every family's work and every store matters; a bad winter is personal; bandits are a real danger, depending on the region.
- **Hamlet and village:** families need homes, food and warmth first, then proper work, clothing and household goods. Each need asks for something new to be made, commissioned and kept supplied, and production lines grow stage by stage (ore to iron to tools), and a home that has what it needs climbs from settlers to established to prosperous. Children grow up, grown children found families and inherit trades. Newcomers arrive when the town is a good place to live; families leave when it is not.
- **First trades:** barter is clumsy. The player feels why coin exists, then chooses between earning a kingdom's coin (dependency) and minting their own (needs metal, economic and military strength, and trust).
- **Town:** the player stops managing families and starts managing a society through taxes, wages, policies, and a government form the culture has opinions about. Influence spreads soft first (trade, reputation, kin), then hard (patrols, garrisons, safe roads).
- **Nation and beyond:** with influence and resources, the player founds towns or takes cities, and borders appear. The world keeps moving on its own. The player picks their own ambition: conquest, economic dominance, or following their people's values. There is no victory screen; the map is the record, and lineages trace back to the first families.

What makes it different: families instead of workers, who build the town, and whose needs and values decide how it does; production lines whose stages can each fail; money that belongs to someone; things are adopted, not unlocked; military, trade, coin, influence, and expansion are one connected system; the player starts small in a full world; and the player can follow a change on the world map back to a family they know.

Main risk: scope. The hamlet-to-village experience must be great on its own, because every layer above it inherits from it.

## Vision

A slow, open-ended civilization sandbox in which culture and economics build on each other. Founding families become hamlets, villages, towns, cities, and eventually nation and global structures. What the player decides is theirs, and the society that grows from it is partly theirs and partly its own.

## Families At Scale

Owner direction, 2026-11-06 and 2026-11-07 (`docs/MASTER_ROADMAP.md`). It supersedes the Houses-first wording that stood here. The old model is `docs/archive/HOUSES_AND_LINEAGE_MODEL.md`.

- **Millions of inhabitants.** The game grows from about 20 people to millions across varied settlements, including cities near or above one million, over a long playthrough. A city of a million is the goal of the end game (owner, 2026-12-29; planned as FW7 in `docs/MASTER_ROADMAP.md`). Land, food, infrastructure, economics and culture set the limits. It's achievable because the simulation runs at the family level, not the person level, with demographic aggregation as populations grow.
- **Households stay the unit.** Demographics exist from founding. Labour is the primary grouping (industry, then occupation). Each household has one primary livelihood, and secondary work still produces.
- **Aggregation preserves the simulation.** A group keeps its spread of values and circumstances, parts of it still choose differently, and meaningful combinations of values survive. Groups form by replaceability, not size or fame. Founding families, historically important lineages and irreplaceable suppliers may stay individual, which changes how they're represented, never their outcomes.
- **Culture is inherited, not assigned.** Values pass through inheritance, circumstance, choice, the reproductive success of the families carrying them, and outside influence. There is no flat inheritance share, and changing work doesn't change inherited values.
- **Prominent families emerge.** They arise from their influence and the people or interests they represent. They get no automatic authority and can return to ordinary representation, while their history stays recorded.
- **Prosperity is not resilience.** Specialization and trade create prosperity and also dependencies. Losing a critical family, supplier or enterprise must stay possible at any scale, from real dependencies only. No importance flags, no survival bonuses.

### Scale guardrails

From the population-scale design (Scale Brief 1), for every new system:
- goods go through `TownLedger`;
- decisions take a profile and a context;
- statistics keep distributions;
- land state summarizes cleanly;
- no new map-size or one-town assumptions;
- keep the source of supply;
- never smooth capacity, and keep shocks discrete;
- skill stays a distribution;
- ownership outlives family detail;
- livelihood and values stay independent;
- rare combinations are never discarded;
- no rule assumes one record is one family.

## One World, Many Views

Owner decisions, 2026-11-06 and 2026-11-07 (`docs/MAP_SCALE_ARCHITECTURE.md`):
- One geographic truth: continuous land in sectors, with the town scale provisionally ×4 the regional.
- Town and regional maps may look different, but they agree on geography, settlement footprints, roads, resource locations and land changes.
- Settlements expand naturally, with no rectangular bounds.
- Reach and influence grow from roads, travel and real activity.
- Seamless scrolling between settlements is not required.

## Land And Founding

Owner decision, 2026-11-07. World generation follows terrain, climate, geography and resource distribution, and it guarantees nothing:
- Some places are excellent for founding. Others are marginal, extremely hard or unsuitable.
- Generation never injects resources or fertile land to rescue a site and never equalizes starts. The player may found anywhere and lives with the land chosen.
- Scouting and land-assessment tools may come later. They reveal conditions and never change them.

Difficulty comes from geography and economics, not from balancing.

## Experience Pillars

A good session should leave the player with:

1. **Attachment to families** - they remember specific households, lineages, and what happened to them.
2. **Economic mastery** - they solved production and supply problems and understand why the economy works.
3. **Watching a society emerge** - values and culture grew out of how families lived, in ways the player shaped but did not fully control.
4. **Pride in what they built** - the settlement, and later the nation, looks and feels like theirs.
5. **The long climb** - the sense of going from a few families to a civilization.

The defining overlap is **culture x economics**: how families live shapes the economy, and the economy shapes how families live and what they value. That loop should be visible at every scale, from one household up to nation and global structures, and it should run between scales: a household's work moves the world, and the world comes back to the household.

## Objectives

- **Open-ended sandbox.** There is no enforced win state.
- **Player-chosen ambitions.** The player can pursue, among others:
  - conquering the map
  - controlling the global economy
  - following where their society's values and culture lead
- Taking the whole map should be possible, but long and drawn-out, in the spirit of Risk.
- Settlement stages (hamlet, village, town, ...) are markers of the journey, not goals the game imposes.

## What Pulls The Player Forward

- **Families' needs** (the first and steadiest pull, owner 2026-11-16) - every home says what it lacks, each rung of how families live asks for something new to be made or commissioned, and a town the player neglects stalls or slips back. Families bring these needs as petitions, and the market day shows what is short.
- **Growth into cities** (owner 2026-12-12) - longer production lines, new districts beside the core map, and the new problems each size brings.
- **Family ambitions** - households want things (a better home, a workshop for their trade, a future for their children) and the player helps or doesn't.
- **Pressures and crises** - winters, shortages, deaths, departures, and other problems worth solving.
- **Neighbors and rivals** - other settlements and cultures to trade with, compete with, or absorb.
- **The player's own chosen ambition** - conquest, economic dominance, or cultural legacy.

## Player Role

**The town's will, not its builder.** The player is an unseen will behind the settlement, not an in-world character or dynasty. Families choose their work and build everything; the player decides on culture, markets and the military, commissions what the town holds in common, and in the founding years may choose the ground (owner, 2026-12-30). The families are the characters, and how they live is the judgment on what the player decided.

Revised 2026-12-12 (owner, `docs/CITIES_DIRECTION.md`). The settlement builder of 2026-11-16 is retired and archived (`docs/archive/BUILDER_DIRECTION.md`). Its lesson stands: a town nobody leads should do worse than a town led well.

## Starting Situation

**Independent frontier.** The player's founding families are free settlers on unclaimed land at the edge of established powers, independent from day one. (For testing coins and trade, a town may also be founded on a nation's land and then belongs to it: owner, 2026-12-23, `docs/COINS_AND_NATIONS.md`.)

## Expansion And Acknowledgement

Ambitions are acknowledged through what the player can do on the map, not through epilogues or victory screens.

- **Influence comes before territory.** A settlement first extends its influence; visible expansion on the map follows.
- **With enough resources and influence**, the player can found a new town or attempt to capture another city.
- The map itself is the record of achievement: towns founded, cities taken, reach extended.

### Influence

Influence is both soft and hard:

- **Soft and relational:** trade reach (where your goods and routes go), reputation and culture (prosperity and stability that attract and sway), and kinship and lineage (families from your town who settle or marry elsewhere carry your influence with them; at scale, related prominent families in different towns; see Families At Scale).
- **Hard:** military presence (patrols, garrisons, safe roads).
- **Hard borders exist.** Influence is a gradient that can overlap and be contested, but territory is ultimately claimed with clear borders.

## Rivals And Threats

The world is not empty and not level:

- **Non-state threats** - highwaymen, gangs of looters, bandits. Present from the start, and their danger depends on the region: some areas are lawless, others are already policed. As the player's society develops, bandits can be driven off the map, which is itself visible progress.
- **Rival towns** - settlements of similar scale competing for land, trade, and people.
- **Established civilizations** - some rivals may already be expanded powers when the player founds their first town. The player starts small in a world that already has big players.

## A Living World

The world does not wait for the player. Rivals, established powers, and bandits act on their own, and events happen both outside the player's influence and because of it. The sandbox is driven by the player's objectives inside that moving world.

The player's towns are among the causes other places live by (owner, 2026-12-29): what they sell, buy, withhold, take or burn changes how people elsewhere eat, work and move. A place keeps the marks, and the player can go and look. Today only wars, marriages, newcomers and towns taken in hand cross over; trade doesn't yet.

## Economy

**Worth isn't one number** (owner, 2026-12-29). What a thing is worth depends on who is asking: what they need, and what they believe.

"Controlling the global economy" can take any form the player pursues, for example:

- **Trade network dominance** - your routes, markets, and merchants carry most of the world's goods.
- **Resource and industry control** - you hold key deposits, the best workshops, or goods others cannot make.
- **Economic dependency** - rivals cannot feed or supply themselves without you, so leverage replaces conquest.

### Money

Decided; full model in `docs/ECONOMY_MODEL.md`. In short:

- No universal gold. Money is mined metal stamped by an issuer; a coin is worth its metal plus trust in whoever minted it.
- Established civilizations have their own coin from the start. The player can use a neighbor's coin (easy, creates dependency and gives the issuer influence) or mint their own (needs metal, a mint, and trust; keeps independence).
- Inside the settlement, shared stores and in-kind tithes come first. Neighbours may lend one another food (changed 2026-12-26, `ECONOMY_MODEL.md` 7).
- Coin is adopted because it makes life simpler and more stable, not because a feature unlocks.

## Knowledge And Technology

**Practice plus contact.** No tech tree. Families get better at what they do, and techniques spread through lineage, apprenticeship, and migration. Trade and contact with established civilizations can bring in knowledge the player's society did not develop itself.

## Government, Laws, And Policy

**The player decides; culture pushes back.** The player can choose government type, laws, and policies. Culture sets the defaults, and the player can change any of them, but changes that go against what the people value carry consequences (unrest, departures, lost trust) scaled to how strongly the culture feels about them.

## Pace

- **Steady, with something to do.** Frequent light decisions (petitions, what to commission or trade), spikes of management at councils and crises, pausing to plan and inspect, and stretches of watching families live in what was built. Not long stretches with nothing to do (owner, 2026-11-16).
- **Fixed clock; the player controls speed.** One simulation calendar for the whole game, with pause and speed controls. Time does not automatically compress as scale grows.
- **Long-to-endless arc.** A full climb to nation and global structures should take a long time. The journey is the point.

## Failure

**Real but recoverable.** Families can leave, decline, or die, and a settlement can shrink badly. Collapse is rare and should be telegraphed. Mistakes cost time, people, and stories, but rarely the whole save.

## Culture

**Mostly emergent, shaped by what the player decides.** Values and culture grow from the conditions families live under: work, prosperity, shortages, layout, neighbors. The player shapes them through what the town commissions, institutions, festivals, laws, and which families or trades they favor. Home is tied to culture (owner, 2026-11-16): what a family needs of its home should come to differ by its values. Culture also sets the default government, laws, and policies, and judges the player's changes to them (see Government, Laws, And Policy).

**Ways of life aren't equal** (owner, 2026-12-29). Different beliefs lead to different kinds of people and different kinds of lives, and some lead to worse ones. The game doesn't even them out, and it doesn't rank them: it shows how people live in a place and what caused it, and the player judges. Causes are rules, goods and events, never a score given to a people.

## Implications For Current Work

These follow from the vision and should guide upcoming sprints:

1. **Culture must affect economics early.** Values are currently placeholders (`agrarian` / `industrial` / `neutral` preference). Real effects on output, preference, migration, and resilience belong in the village stage, not "much later."
2. **Recoverable failure needs failure states.** Today shortages only block growth. Families leaving, falling into hardship, and settlement decline need to exist.
3. **Families' needs are the core loop, not polish.** The home ladder (`HomeLadder`) is the first version: one ladder for all, better work and contentment as its reward. Next: building upgrades tied to it, including keeping higher tiers up (owner decision 3), and needs that differ by culture (owner decision 4).
4. **Neighbors and rivals are in scope.** The inert neutral town should eventually become a living neighbor. Conflict and military are in scope for the long arc; population already counts as military potential.
5. **A world-scale map is required eventually.** The direction is set in One World, Many Views and `docs/MAP_SCALE_ARCHITECTURE.md`.
6. **A fixed clock has costs at scale.** At 12 minutes per game year at 1x (since 2026-10-20), centuries of history need higher speed options later. Household-by-household simulation must give way to weighted family records (Families At Scale; roadmap Phase 4), or late-game ticks will be too slow.

7. **Influence is a core system** with two layers: a soft, overlapping influence gradient and hard claimed borders. It gates founding new towns and capturing cities. Founding a second town is currently blocked in code; it should unlock through influence and resources rather than stay blocked.
8. **Defense matters early.** Bandits and looters can threaten a hamlet, so some defensive response (militia is already a listed household responsibility in `docs/archive/PROJECT_OWNER_QUESTIONS.md`) belongs earlier than full military systems.
9. **World generation must place established powers and bandit regions.** Some rivals exist at full scale from day one, and regions need a lawlessness level, so the world needs pre-built civilizations and contested frontier, not only empty land and one neutral town.

10. **Rivals need their own agency.** A living world means AI settlements and powers that grow, trade, and act independently, at a simulation depth the scale audit's aggregation bands can support.
11. **Skill and technique are household data.** Practice-based progress means families carry trade skill that can be inherited, taught, and carried by migrants, extending today's `family_trade` inheritance.
12. **Culture needs opinions about policy.** Values must be able to approve or resist specific laws and policies, so values need to be structured data, not labels.

## Open Questions

- How should a family's culture change what it needs of its home, and what a good home looks like?

- What is the first value or cultural trait that should have a real economic effect?
- How long, in game years, should the climb from founding to the first nation-level structure take?
