# Founding and Leadership

**Owner direction (2026-11-08 and 2026-11-09):**
- Towns the player doesn't run should do well on their own. The player's town should fall apart without leadership.
- The player's play should matter more than anything else for success or failure. Sites may differ wildly: an easy site may survive even really bad play, but it will be clearly weaker, with a smaller economy, fewer families and less cultural development.
- The player decides the trades of the starting families as part of preparation.
- Later, the player will appoint individuals to offices, chosen from families high in prestige. That system is not built yet; keeping a family at its work is the step before it.

## Why

In the matched comparison (`PLAYER_AUTHORITY_INVESTIGATION.md`, section 9), luck outweighed play:
- For a single player, people at year 6 varied across sites by a standard deviation of 20–40. At a single site, the choice of player moved them by about 15.
- Most of that luck was which families founded the town. On the same kind of land, different founder sets gave 25, 25 and 0 people.
- Failed towns spent a median of about 1,700 household-days without tools, against about 10 in towns that did well. The spiral: food runs short, so the toolmaking family turns to food to survive; tools run out; every trade slows; and food gets shorter still.
- No lever could break the spiral.

## What is built

- **Preparation** (`FoundingPreparation`).
  - Before founding, the inspector lists the six founding families, with each one's life stage, size and callings. The player sets each family's trade (farming, woodcutting, toolmaking, fishing, hunting or herding) or leaves it to the family.
  - The preview uses the founding seed drawn when the site is chosen, so these are the families who found the town.
  - A prepared family starts established in its trade. Its choice of work weighs "it came prepared for this work" as strongly as a calling (3.0), and that pull yields to hunger the way a calling does.
  - Its values stay its own, so a family prepared against its calling feels both pulls.
- **Keeping a family at its work** (`KeptAtWork`; the family's card on the Families page).
  - In a shortage, the store feeds kept families first and the rest share what is left (`HouseholdEconomy.feed`, `TownCommons.feed_from_table`).
  - While the store holds food, the family weighs "the town keeps it at this work and feeds it first" (3.0) in staying. Once the store is empty, that pull yields to hunger.
  - The cost falls on the other families. Keeping everyone keeps no one.

## Judging it

Judge it by the test the owner set, not by how unattended towns do: at a single site, the spread between players must be larger than the spread across sites for one player. Players in `tests/sim/divergence_check.gd`:
- **none:** no player.
- **careless:** founders' trades chosen at random, and nothing after.
- **prepared:** sensible founding trades (a toolmaker, a woodcutter, a fisher where there is water, farmers), each slot given the family whose calling fits it best, and nothing after.
- **led:** prepared, plus keeping its toolmaker at its work, the attentive player's appeals, and home land.

## Results

Pending: batch F1, 5 lands × 3 starts, 6 years, ordinary.
