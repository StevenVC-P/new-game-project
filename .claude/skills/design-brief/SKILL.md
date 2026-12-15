---
name: design-brief
description: Write a design brief for a new or changed game system in this project (an industry or production chain, a resource, a population or settlement-scaling mechanic, a map or geography feature, a player decision or policy), or analyze an existing mechanic. The brief covers the player decision it creates, the systems it touches, its scale abstraction, its historical grounding, its first milestone and its measures. Use before implementing a mechanic.
argument-hint: "<opportunity> [lens: economy|population|geography|agency|history]"
---

# Design brief

Brief for: $ARGUMENTS

Write it to the path you were given (default `docs/sprint/briefs/<id>.md`). Keep it to 1-3 pages. A brief points to existing docs; it doesn't restate them.

## Template
```
# <Title> (brief <id>, <date>)
Status: proposed | approved by director | built | rejected
## The problem                      what's missing or wrong now, with evidence (numbers, a playtest quote, a doc)
## The player's decision            what the player decides, how often, what the right answer depends on; what families do on their own
## How it works                     the rules, step by step, in game terms
## Systems it touches               existing classes and files; what each gains; goods through TownLedger; rates in economy_balance.gd
## Scale                            what is per family, what is aggregated, the cost per day at 20, 200 and 2,000 households
## Grounding                        historical or real-world basis for the rates (sources), or "game convention" and why
## First milestone                  the smallest coherent version, behind a switch (meta name), default off or inert
## Measures                         what is compared (switch on against off, same seeds), the measures and what success looks like; costs to watch
## Owner calls                      open or settled decisions it touches: options and a recommendation
## Risks and the cheapest check     the riskiest assumption, and how to test it before building much
```

## Lenses: check the ones that apply

**Economy (industries, production chains, resources, labor, consumption, trade)**
- Inputs, outputs, labor days, tools and land per unit; where the good is stored, whether it spoils or decays, who owns it (TownLedger shares).
- The chain's first link has a hand-work stage (`BuildingTiers.TIER0_TO_TIER1`), so families can take it up. Workshops the player builds have a site and a deposit, if they need one (`TownDeposits`).
- Demand comes from real needs: need buckets, the home ladder, other chains. No demand invented to make a chain run.
- Trade: barter with traders (`TownTrade`), market day (`TownMarket`), prices from demand and supply.
- Fragility: which single family, supplier or deposit could fail the chain, and what reserves or alternatives exist.

**Population and settlement (household growth, urbanization, infrastructure)**
- Household lifecycle: marriage, children, succession, migration (`docs/HOUSEHOLD_LIFECYCLE_SUCCESSION_MODEL.md`). Food scales with people; labor comes from household capability.
- New problems at scale: crowding, water, waste, fire, disease, distance to work and to stores, land running out, social strain. Each emerges from state, not from a size threshold that flips a switch.
- Stages (camp, hamlet, village) mark the journey; they don't unlock.
- Scale guardrails (GAME_VISION → Families At Scale): no rule assumes one record is one family; keep distributions; never discard rare combinations.

**Geography and maps (terrain, resources, land use, transport, regions)**
- One geographic truth: regional tiles are a pure function of position; town maps never use the game RNG; generated worlds use only the generator's RNG, in a fixed order (`.claude/rules/maps-and-determinism.md`).
- Generation guarantees nothing: no rescue resources, no equalized starts.
- Land use goes through `LandUseRecord` and the town's land systems (woodland, farmland, deposits). Decoration never shows what the data doesn't hold.
- Does it change the world fingerprint? Then existing saves refuse to load, and the brief must say so.

**Player agency and UI**
- The decision rhythm: frequent light decisions with spikes of management (FAMILIES_LEAD_PLAY.md). Does it add a petition, a council lever, something to build, or a policy? How often, and what does auto-pause do?
- The card shows the consequence (the calling trap: a "yes" whose cost wasn't shown).
- Good play should beat no play and bad play, and should matter more than the site. How will the stand-in players (none, strict, wise, generous) test that?
- Orders don't work here: answer families and shape the town; don't command them.

**History**
- Period and region the rates come from; whether the technique would plausibly be known, adopted by practice, or brought by contact.
- Ask the director for the `historian` agent when a number matters and isn't already in the project.

## Analyzing an existing mechanic
Same template, filled from the code and the docs: how it works now (with file:line), what decisions it creates for the player (often none), its measured effects (the results docs), its gaps, and three improvement options ranked by value per cost.
