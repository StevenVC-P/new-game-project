# Household Simulation Philosophy

This project is a settlement game whose citizens are families. Families choose their work and build the town; the player decides on culture, markets and the military, and what the town commissions. It is not a game about anonymous worker slots: the household is the basic social, economic and cultural unit, and what the player decides is judged by how the families live.

*Rewritten 2026-11-16 for the builder direction (owner; `docs/archive/BUILDER_DIRECTION.md`), which is retired since 2026-12-12: families lead and build everything again, and the player decides on culture, markets and the military (`docs/CITIES_DIRECTION.md`).* Where this page says the player builds, read the town commissions and families build. The household model below did not change.

A house is not simply population storage, and it is not just worker capacity. A house anchors a productive family or social unit. The household is the place where labor, values, survival pressure, prosperity, and cultural continuity meet.

## Core Idea

Households are the DNA of society.

Households shape labor behavior. Labor behavior shapes the economy. Economic pressure shapes settlement structure. Settlement structure shapes culture. Culture shapes politics, expansion, conflict, and long-term civilization identity.

The long-term goal is to show how lived values and household conditions affect economies, and how those effects scale up into regional and eventually world-shaping patterns.

## Families Build, The Player Decides

- **The player** decides what the town commissions and which land opens, what it trades and stores, what it values (wisdom, councils, petitions) and how it defends itself. The player never places a building or sets who works where.
- **Families** choose their work and build their homes, workshops and the commons the town commissions. They say what they need, and how well each home lives is the measure of the player's town (`HomeLadder`: settlers, established, prosperous). Homes that live well work better, endure hard times and draw newcomers. Homes left short slip back, and families who go without for long enough leave.
- **The simulation is the town's character, not its engine.** Families keep their values, trades, lineages, skills and memories, and these show in what they need, how well they work, and whether they stay. They do the work; the player sets the course.

Owner, 2026-11-16: "home is really tied to culture". What a home needs, and what a good home is, should eventually differ by a family's values, not be one ladder for everyone. That is open design work (`docs/archive/BUILDER_DIRECTION.md`).

## Population And Labor

Population should not equal workers.

Population represents mouths to feed, shelter demand, demographics, family size, future growth, military potential, and cultural continuity.

Labor should emerge from household capability. Labor capacity should represent the household's real productive ability, eventually influenced by:

- working adults
- adolescents and helpers
- dependents
- elders
- health
- tools
- values
- prosperity (today: the home's rung on the ladder)
- season
- household stability
- cultural expectations

Prototype versions can use abstract values, but the intended direction is:

```text
household structure -> effective labor capacity
```

not:

```text
house = fixed worker slot
population = raw workers
```

## Households As Productive Cultural Organisms

A household should eventually:

- consume resources
- produce or contribute labor
- reproduce and raise children
- pass on values
- accumulate wealth or fall into hardship
- prefer certain work types
- migrate or stay based on pressure
- become more or less stable over time

Values should not be flavor text. Values should influence real outcomes, including:

- productivity
- resilience
- fertility and family size
- migration willingness
- risk tolerance
- preferred industries
- reaction to shortages
- willingness to fight
- openness to trade or innovation
- social instability
- what a family needs of its home
- regional identity over generations

## Design Target

The long-term design target combines:

- a settlement builder's planning and production chains, where the player's choices visibly decide how the town does
- a needs-driven growth loop: families' needs rise as they live better, and meeting them is how the town grows
- Dwarf Fortress-style values, personality, and emergent culture, carried by families
- regional, state, and nation scaling where local household behavior aggregates upward

Individuals may appear as walkers or expressive city life, but households are the main economic and social simulation unit.

## Scaling Principle

Simulate households deeply enough to create meaningful behavior. Represent individuals expressively, but do not require every visible citizen to be a full economic simulation entity.

Layering should work like this:

```text
Individuals express households.
Households aggregate into cities.
Cities aggregate into regions.
Regions aggregate into states.
States aggregate into nations.
```

Each higher layer should inherit patterns from lower layers instead of inventing behavior independently.

## Player Agency

The player decides, and families respond. The player:

- lays out the settlement and builds every workplace, home plot and road
- assigns work, or leaves families to the work nearest to hand
- builds the production chains that answer families' needs
- manages shortages and decides what gets built first
- creates conditions where certain values and household types thrive

Families respond through how they live: what they lack, how well they work, how content they are, whether they stay, and, later, their opinions of the player's laws and policies. The player's success is visible in the town's homes.

Assignments connect to households: their values, their capacity, and their lived situation.

## Important Distinction

Avoid designing labor only as a scarce strategic abstraction like generic worker points or mana.

Labor should represent household capability. If a system needs a worker number, that number should usually be derived from household state rather than attached directly to a house or raw population total.

## Current Known Tension

The household and labor refactor exposed a mismatch:

- one household currently represents about 4 population
- each household currently provides only 1 labor capacity
- food consumption scales by population
- production scales by labor capacity

That mismatch is useful because it shows where the prototype still needs a clearer answer to what a household represents and how much productive capacity a household should realistically provide.

Do not solve this by reverting houses to raw worker slots. Future work should evaluate the code against this philosophy and redesign formulas so households remain meaningful social units.

## Acceptable Prototype Simplifications

Short-term abstractions are acceptable when they point in the right direction:

- a household may have a single abstract preference
- a household may have a simple labor capacity value
- visible walkers may represent household activity rather than individual people
- production can remain simple while the model is being shaped
- city-level resources can stand in for household inventories temporarily (the ladder shares the town's soft goods out a whole home at a time)
- one needs ladder for every family, before needs differ by culture

These shortcuts are dangerous if they become permanent design anchors:

- houses directly granting generic workers
- population being assignable as raw labor
- household values affecting only text or colors
- city behavior ignoring household behavior
- higher-level regional systems inventing culture/economy without household roots
- tuning numbers to hide conceptual mismatches instead of clarifying the model

## Agent Implementation Warning

Local agents may be used for real implementation work when explicitly assigned bounded objectives.

Feature branches and checkpoint commits are required for reviewable progress.

The game is a settlement builder, but its citizens are households, not worker slots. Agents must not reduce families to anonymous workers to make the builder simpler.

Baseline household labor capacity is one responsibility unit by default. Household population is demographic weight, consumption pressure, growth potential, and family continuity, not directly assignable labor.

Household maturity means age/stage, such as young, middle, and old, and should mainly affect family growth, dependents, succession, and new household formation.

Formula changes involving household population, labor capacity, food consumption, production, reproduction, values, migration, prosperity, or maturity are product-design changes unless explicitly scoped.

Short-term abstraction is acceptable only when it points toward household-derived behavior.
