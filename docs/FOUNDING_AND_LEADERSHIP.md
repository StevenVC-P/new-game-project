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
  - Picking a site opens the "Prepare the founding" window (`FoundingDialog`; owner, 2026-11-10). It shows:
    - the site: its survey (what the land holds), then "What this land means" (`SiteSurvey.get_assessment`, sprint GEO1b), read from the same town map, the climate and the economy's numbers, judged within 12 tiles of the heart (twice a woodcutter's full reach):
      - winter fuel: the founders' yearly hearth wood (TownFuel's rule) against the years of it standing in the woods near the heart;
      - food: at most how many fields the near farmland holds (patches don't all pack into whole fields) against the fields the founders need, and up to how many fishers and hunters the near water and woods sustain (told as the people they feed year after year, at the level the stocks settle to; the first years give nearly twice that);
      - what the land invites (quarries and stone homes, lime, bricks, wool) and lacks ("No stone: homes of timber, earth or brick");
      - the likely first hardship: firewood when the near woods hold under 10 years of hearth wood, hunger when the near land feeds under twice the founders, whichever is tighter; otherwise none stands out;
      - against the last site looked at: winters, farmland, woods (in years of fuel, or timber where one site burns none), fishing water, stone and clay. The last site's numbers live only in the window's state, never in a save; a site looked at again is not compared with itself.
      - In a window too short for it all, the comparison gives way first, then wild food, what the land lacks and invites, and the hardship; fuel and food stay longest.
      - It only reads (roadmap settled decision 3: assessment reveals conditions and never changes them). Its thresholds are survey wording, not rules the game plays by.
    - the founding compact;
    - the six founding families, each with its life stage, size and callings, and a row of trade chips (Own, Farm, Wood, Tools, Fish, Hunt, Herd).
  - Its button founds the town and opens it.
  - "Back to the map" (or Esc) keeps the choices, and the inspector's "Prepare the founding..." reopens the window. Right-click clears the site.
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

Batch F1 (2026-11-09): 5 lands × 3 starts, 6 years, ordinary, with the same sites and founders for every player. The towns no one leads came out exactly as in G1-direct (6 of 15 ok, 222 people), so nothing changed for a town no one leads.

| Player | Towns ok | People | Paired vs none (better/worse) |
|---|---|---|---|
| none | 6 of 15 | 222 | — |
| careless | 5 of 15 | 235 | +0.9 (3/4) |
| prepared | 9 of 15 | 638 | +27.7 (7/2) |
| led | 12 of 15 | 871 | +43.3 (11/1) |

People at year 6, averaged over the three starts on each land:

| Land | careless | led |
|---|---|---|
| balanced | 38 | 38 |
| fertile valley | 18 | 60 |
| forested | 7 | 69 |
| marginal | 15 | 96 |
| rocky highland | 0 | 27 |

**Against the owner's test:**
- **Play now matters as much as the site, but not yet more.** At one site, the players' spread has a standard deviation of 22, up from about 15. For one player, the spread across sites is 24 for careless and 39 for led. Played well, a town's people at year 6 average about 4 times what careless play leaves (58 against 16).
- **Hard sites still decide some towns.** Balanced start 0 and rocky highland start 2 die under every player. Those starts are the founder sets that are unlucky whoever plays.
- **Bad play on easy land is not yet "survives but weaker".**
  - Careless play on fertile valley died in 2 of 3 starts, because random trades can leave too few farmers.
  - On balanced start 1, careless play (81) beat led play (65).
- **Leading costs evenness.** The wealth Gini is 0.69 led against 0.28 careless, because kept families eat first.

**Open:**
- whether to strengthen leadership further (warnings that name the cause, keeping more than one trade);
- whether the hardest starts should stay lethal;
- whether careless play on easy land should be harder to kill.
