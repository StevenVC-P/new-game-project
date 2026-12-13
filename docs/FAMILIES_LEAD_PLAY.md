# Families Lead, You Play

**Status: FL1 built and measured (2026-11-21) on `feature/families-lead-play`, unmerged.** The owner approved the proposal ("I like that") with all eight recommendations, and asked for a playtest by stand-in players of how often a player decides and how much play matters. Results: decisions now come often, but without spikes; one petition (calling) is a trap that makes answering worse than ignoring; without it, good answers pay. Next decisions at the end.

## What the owner said (2026-11-21)

- "I like the family led town but the game play became more watching than anything else."
- What they enjoy: "the town growing and developing from different play throughs, seeing if I can [make] different mixes of culture and economics work."
- What they need: "I need to feel like I'm playing a game, that means making decisions often without feeling too busy except for spikes of management every so often."

So the families stay in charge of their own lives, and the player gets a rhythm: frequent light decisions, with spikes of management now and then. Success is judged by two things: the decision rhythm, and how differently towns turn out across playthroughs.

## What we already know

- **The watching is measured** (`docs/player_agency/A_activity.md`, families leading, one game month to one real minute). After the first half hour, 85–90% of minutes bring nothing new to decide. New decisions arrive about one minute in seven, in clusters, with quiet stretches of up to half an hour. The one or two decisions always open ("no clothing to be had") stay open for months and read as background.
- **Playtest run 1** (2026-11-16): an easy town left alone was stable and small, and "I just felt unneeded."
- **Orders don't work** (`feature/leadership-responses`, unmerged): when asks became orders, "towns collapse as orders fight" (L3). The player's power should be answering families and shaping the town around them, not commanding them.
- **The families-lead systems hold up.** Work choice, reconsideration, regard, wisdom, larders, tax stances and working to need are on `develop` and tested. Wisdom, the cultural lever the builder lacks, works here.

## Why it became watching

1. Every lever is set once and then waits months (the priority, a wisdom, an ask).
2. Nothing comes to the player: families decide quietly, and the game never says "this needs you."
3. On easy land the town needs nobody.
4. Few decisions have a right answer that depends on the situation.

## The proposal: three rhythms

### 1. The steady rhythm: families bring you petitions

A **petition** is a small decision a family brings to the player, grown from the town's real state. Nothing is invented, and no shortage is created to make one. Each petition has two or three answers. Every answer acts through a system that already exists, and the family remembers it (`TownRegard`).

First kinds (each from a system that already holds the situation):

| Petition | Arises when | Answers act through |
|---|---|---|
| **Relief:** "The Ashfords are short this winter." | A family nears danger and its own means are spent (`TownCommons`) | Give from the stores held back, lend, or refuse (release, ledger, regard) |
| **Land:** "We want the east woods for a field." | A family's ambition needs land that others use (`FamilyAmbitions`, `TownWoodland`) | Clear them, keep them, or offer other land |
| **Work:** "We'd take up tool-making, if the town backs us." | A review weighs a change, or the town lacks a trade (`OccupationReview`, `FamilyInitiative.get_shortage`) | Back it (tools or stores toward the change), stay neutral, or ask them to stay |
| **Newcomers:** "A family from the coast asks to settle." | An arrival is possible (`HouseholdMigration`) | Welcome them, with where they settle; or turn them away. Their values change the town's culture mix |

- **The pace is governed.** Aim for one new petition every 2–3 real minutes (2–3 game months) outside spikes, never more than one or two open at once. A quiet town gets fewer; a strained town gets more.
- **The game never blocks.** An unanswered petition expires, and the family decides for itself, just as it does today.
- **Petitions replace the background cards.** "No clothing to be had", open for months, becomes a family asking for something specific, once.

### 2. The spikes: councils and turning points

A **council** is a short management screen at natural moments, the only place the big levers change by default:
- **Each season's start:** tax and giving back, the priority, wisdom, and the next common work to build.
- **Turning points:** founding, the first winter, reaching hamlet or village (each stage offers a new institution or common work to choose), a raid or famine, a trader's visit.

This folds the Community page's always-open levers into a few moments (the owner found that UI "really messy"), and it makes the spikes the game's own.

### 3. Between: the player builds the commons

Families build their own homes, fields and workshops, as they do now. The player builds and keeps up **what everyone holds in common**: storehouses, wells, roads, the granary, the watch, the meeting hall, cleared land, and the stone and craft workshops that are already player-built. This was the original North Star ("the player controls what the community holds in common; families decide what is their own"). Growth runs into needs no single family can meet, which gives the player something to build between petitions.

### Pace control

The game **pauses itself** when a petition or a council opens, and offers to run fast through stretches with nothing open. Both can be turned off.

## Replayability: culture and economics as the experiment

The owner's fun is comparing towns. Later milestones, not the first:
- **Choose the founders' culture mix** in the founding window (values as well as trades), so a run can start as an experiment.
- **A town chronicle** that sums up a run's culture and economy (values spread, tax and release history, wealth spread, trades, what happened) and compares it with earlier playthroughs.
- **Tax stances Stage 2** (neighbours resent hoarders) feeds petitions naturally.

## First milestone (FL1), the smallest coherent version

1. **Families lead by default again**, with the player building the commons. The builder stays a Town rules choice. *(Superseded 2026-12-12: the builder is retired, and the commons become commissioned, `docs/CITIES_DIRECTION.md`.)*
2. **Petitions v0:** the four kinds above, a pacing governor, expiry, and memory through regard. One sidebar card for the open petition, and its answers.
3. **Season councils v0:** one screen at each season's start, holding the existing levers (tax, release, priority, wisdom). Levers stay changeable anytime from the Community page.
4. **Auto-pause** on a petition or council, with a setting.

Not in FL1: the founding culture choice, the chronicle, new common works, new institutions.

**Validation:**
- The decision rhythm, with `tests/sim/attention_observer.gd`. Target, after founding: a new decision in one minute of two or three (against one in seven), no stretch over about five minutes without one, and spikes at the seasons.
- That answers matter: matched runs of stand-in players who answer petitions differently (generous, strict, ignoring) should diverge more than the same player on different sites.
- That culture shows: founders with different values should end in measurably different towns (the divergence check's tables).
- Saves: petitions and councils survive a load (the `save-determinism-auditor` agent before merge).

## What FL1 built

- **Families lead by default again** (`main.gd`, `families_lead_by_default`; `-- --builder` for the builder). Town rules offers both, and a setting for auto-pause. *(Since 2026-12-12 Town rules offers families leading only; `--builder` is for development and tests.)*
- **Petitions** (`TownPetitions`), six kinds. The first four were proposed; a smoke run showed a well-led town got none in two years, because relief, work and land arise only in trouble. Two everyday kinds were added, so a town doing well still brings decisions:

| Kind | Arises when | Answers |
|---|---|---|
| Relief | a family is in danger with its own food spent, and the community holds 20 days of its eating | give it, or refuse (trust, lessons, fairness judged by others) |
| Land | a family waits for a home and no spot is left on residential land | set a block aside, or not now |
| Work | the town makes none of something essential and will run short within the season | back the best-suited family (it weighs it as strongly as a calling and looks at its work now), or decline |
| Newcomer | a family has just arrived | welcome it (contentment), or turn it away (it leaves at once) |
| Settler | a family would have come, but no house stands empty | build a home for newcomers, or not now |
| Calling | a family's calling is work only the town builds (a carver's shop, a quarry, a watch post), with a site for it | build it, with the family to work it, or not now |

- **The pace:** at most one new petition every 40 days, two open at once; unanswered, a petition lapses after 30 days and changes nothing. A town no one answers plays exactly as before (`tests/town_petitions_validation.gd` compares 240 days with and without).
- **Councils** at each season's start (after the first), open 10 days: a card with the levers' state, opening the Community page.
- **Auto-pause** when a petition or council opens (`main.gd`, `pause_for_new_decision`); the setting is kept in `user://settings.cfg`, not in saves. The first day after starting or loading a game only notes what is open, so a petition opening that day doesn't pause.
- **The home ladder** runs where families lead too (decision 7). Two side effects: household goods wear out slowly there, as in the builder (about one item a day for the town rather than one a family); and an old families-lead save turns the ladder on mid-month, so its first partial month can count toward a family's rise (once per save; left as is so the merged code is the measured code).
- **Stand-in players** (`tests/sim/divergence_check.gd`): generous (yes to every petition), strict (no to every one), wise (answers by the town's state; at the autumn council holds back stores for winter and releases them in spring; takes up a wisdom), and led_wise (led, answering as wise). `--meta=wise_refuses_callings` and `--meta=wise_keeps_release` take the wise player's choices apart. `tests/sim/summarize_play.py` makes the tables.

## What FL2 built

Decisions 9b and 10, built behind switches on `sprint/2026-11-27/fl2` (the sprint mission authorized the recommended options; the owner's call on both is still open). Not yet measured.

- **The calling's cost on its card** (`TownPetitions.get_calling_cost`). A calling card now says what the family's leaving would cost: "They would leave their farm: the town would make about 33% less food, 62% of what it eats, against 91% now." Food is set against what the town eats (the same reading families use, `FamilyInitiative.get_food_ratio`); wood or tools against what the town will use over the coming season, and whether its store covers the gap. The family's share counts its holding and any work of that good it is building or has claimed, such as an upgrade of its field. The numbers are worked out from the town as it stands whenever the card is drawn. They read the day's working values (spare time, secondary work), which aren't saved, so right after a load, before the first day passes, the card's numbers can differ; from the next day on it is the original's card. The simulation itself is unaffected. The wise stand-in keeps FL1's floor and reads the same numbers: it says yes to a calling only while the store holds 30 days of food (a wise player checks the stores going into winter), and then only if the town would still make about 110% of what it eats (for a food producer) or that good wouldn't run short (for anyone else). Off with `--meta=no_calling_cost`, which restores FL1's card and FL1's wise rule (yes while the store holds 30 days of food).
- **Non-urgent petitions wait for the council.** Work, land, calling and settler petitions no longer open as they arise. When a season's council opens, those scans run, and up to three (`PETITION_COUNCIL_MAX`) open with it the same day, taking the kinds in turn. These three don't count toward the 40-day gap or the two-open cap. A settler turned back for want of a house since the last council is brought to it, if no house stands empty by then. Relief and newcomers come as they arise and keep FL1's pace among themselves. Petitions brought to a council lapse after 30 days, as before. The first season has no council, so the first non-urgent petitions wait for summer. Auto-pause needs no change: everything opened on one day is one pause. Off with `--meta=fl1_petition_pacing`, which restores FL1's pace and scan order.
- Tests: `tests/town_petitions_fl2_validation.gd`. The FL1 test also checks that an unanswered town plays exactly as before with both switches on.

## What FL3 and POL1a built

The first milestone of `docs/sprint/briefs/POL1_standing_policies.md` (owner, 2026-11-28), on `sprint/2026-11-27/pol1a`. Not yet measured.

- **FL3: newcomers wait for the council** (on; off with `--meta=fl1_newcomers_on_arrival`, which restores FL2; FL1's pacing keeps FL1's newcomers). On arrival a family is noted and nothing opens. At the next council it is brought first in each turn of the kinds, within the three a council brings; a newcomer not brought stays, as an unanswered one does, and doesn't wait for another council. Its card says how long it has lived here and what work it has, and that turned away now its work goes to whoever takes it up; the answers are unchanged. Cards for newcomers, settlers and relief now show their readings (food days, families thinking of leaving, empty houses; timber against a home; the community's food after giving).
- **POL1a: the hamlet's standing policies** (off unless `--meta=pol1a_policies`). Once the town is a Hamlet, the player can set three rules on the Community page's Policies section: welcome newcomers while food holds D days counting them; build a home for settlers while food holds D days and timber covers it; give relief while the community keeps D days after giving (D in steps 0-90, starting at the wise stand-in's 30, 45 and 30). A rule says only yes; otherwise the petition comes to the player as before, its card saying why. A rule's answer is the player's answer (same trust, lessons, fairness), doesn't pause, and counts toward neither the gap nor the caps. The welcome rule answers on arrival, so a welcomed family never waits for the council; the homes rule builds when a settler is turned back. The gathering is needed for all three and a compact for relief; without one a rule pauses. Answers show as Overview notices; a misfire (food below the rule's days or a family starting to think of leaving after a welcome or a home; the community below its days or the family leaving after relief, within 60 days) flags the rule, and at the next council up to two come up for review (keep, change a step, suspend). Nothing adjusts itself.
- **Newcomers lead each turn of the council's round,** so with three places a council can fill before it reaches a calling or a settler. Those wait for the next council (a settler turned back keeps waiting until the council reaches it); the FL3 measure counts them.
- **Switches and saves.** Whether a town uses policies is its own saved choice (`City.policies_enabled`, off by default, so older saves load with policies off; the meta `pol1a_policies` sets it for comparison runs). Switched off, its rules and log are kept. FL3's off switch (`fl1_newcomers_on_arrival`) and FL1's pacing are still comparison metas, not saved: make them saved fields before they become player settings.
- Tests: `tests/fl3_newcomers_validation.gd`, `tests/town_policies_validation.gd`. Stand-ins `policy`, `policy_only` and `careless_policy` in `tests/sim/divergence_check.gd`.

## What POL1b built

The village's by-laws and the meeting hall, on `sprint/2026-11-27/pol1b`, under the same saved `City.policies_enabled` (meta `pol1a_policies`). Not yet measured beyond a smoke run.

- **The unlock.** Checked monthly, and only while policies are on, so a town without them plays as before field for field. The Village tier unlocks on the first check that finds the town holding the Village title and a new problem: a family whose water takes half the cap's time (URB1a, under `urb1_water`), a weaver with no wool in store (IND1a, under `ind1_cloth`), or one of the two stand-ins that exist in the default game: a workplace waiting for its successor after its family ended, or a workplace whose carrying and walking take a quarter of its day. The signal is noted beside the day, and the next council announces it. Once earned it stays (the brief's recommendation); `pol_unlock_by_conditions` was not built.
- **By-laws need a meeting hall.** A new common work (`meeting_hall`: 12 timber and a tool, 12 days' building, nobody's workplace, families help as with any common work), offered on the Planning page only with policies on. A by-law is a backing or callings rule, or a Hamlet rule using anything a Hamlet rule can't: a second or third condition, the "no" fallback, a quota or a budget. While no hall stands, every by-law pauses, its petitions come to the player, and the council says why. Plain Hamlet rules don't need it.
- **Conditions on up to three readings,** each the number the card shows: newcomers by food days, families thinking of leaving, and whether they have taken up work; settlers' homes by food days (with timber, as before) and families leaving; relief by the community's days after giving and how often the family has had relief; backing by the shortage and whether the backer's own work is food, wood or tools; callings by food days, the share of what the town eats it would still make, and whether another good stays covered. A passed-up card names the first condition that failed.
- **The "no" fallback:** on arrival a rule may only welcome; a newcomer it doesn't welcome waits for the council as under FL3, and the fallback applies there, once the family has had its chance at work. A by-law can turn a newcomer away, refuse relief, build no home, decline backing, or put a calling off, logged with why and shown as a notice, without a pause.
- **The newcomer quota** (0-8 a year; 0 closes the town) counts the families the rule has welcomed this calendar year. **Relief's budget** (2-30 days of the town's eating a season) counts the food the rule has given this season, new on the council's day (the councils' calendar), and needs a storehouse standing. Both are kept in the rule itself, so they save with it.
- **Backing and callings by-laws** answer at the council, as their petitions arise there. A work petition a by-law has answered is not brought again that council for another family.
- **The council card** also says what rules answered in the player's name last season ("Rules answered 6 last season: 4 yes, 2 no"), so refusals are visible without opening the section.
- **Misfires:** after relief, given or refused, a family gone for any reason within the watch (leaving, dying or ending alike, as POL1a's "left anyway" counts it), the town running out after backing was declined, food falling below the rule's days after a calling was built, besides POL1a's. Misfires and reviews are tallied (`newcomer:misfire:policy`, `newcomer:review:policy`), so a run's record outlasts the two-season log; `divergence_check.gd` puts them in each TOWN line's `policies` block and the attention lines.
- **Stand-ins:** from Village, `policy`, `policy_only` and `policy_open` build a meeting hall and set the wise player's by-laws (back what the town lacks; callings while food holds 30 days and the cost card allows; newcomers and homes only while no family thinks of leaving). `policy_open` welcomes at 0 days and builds homes at 30. `policy_closed` turns every newcomer away and builds no home for settlers, by hand at Hamlet and, for newcomers, by by-law from Village (a quota of none, else turn them away).
- **The player's switch:** the Policies section now shows whenever petitions are on, and its first card is "Standing policies: On / Off", setting the saved `City.policies_enabled` (off by default; main.gd's `set_policies`). Off, the section holds only that card, and the rules are kept.
- The heed and founders'-values readings were POL1a's and are unchanged. Not built: the culture model's Policy Reactions (owner call 1), the Early Town tier (POL1c).
- Tests: `tests/village_policies_validation.gd`.
- **Smoke (2026-11-29; `policy`, `--meta=pol1a_policies --compact=shared`, balanced and fertile_valley, 2 starts, 5 years):** 3 of 4 towns held the Village title by year 5, but the by-laws unlocked in only 2, late (days 1602 and 1722), both by the succession stand-in: a workplace left vacant when its family ended or left. The travel stand-in never fired (the largest travel share was 0.13 against 0.25), and water and IND1a's input are off by default. In the balanced town the stand-in built a meeting hall and the callings by-law answered (one built, one passed up); misfires were tallied (relief 2: a family left anyway after relief). So in default play the Village tier comes late, if at all: the unlock waits on the signals more than the title.

## Results (2026-11-21)

Matched runs: five site kinds, three starts each (15 towns a player), five years, the shared compact, one game month to one real minute. Baseline FLP0 is `develop` before FL1 (`f92f537`); FL1 is `cdb749f` (FLP1a, FLP1b); the diagnostics FLD1–4 are `60a5ee5` (harness switches only). Medians across towns.

### How often the player decides

| | Baseline, minutes 0–30 / 30–60 | FL1, minutes 0–30 / 30–60 |
|---|---|---|
| New decisions per 10 minutes | 3.0–5.3 / 2.0–3.3 | 8.0–11.0 / 5.7–9.0 |
| Of them petitions or councils | none | 48–63% / 61–74% |
| Minutes with a new decision | 20–37% / 17–30% | 57–70% / 50–60% |
| Minutes with 3+ new decisions | 3% / 0% | 3–10% / 0–7% |
| Busiest minute | 3 / 1–2 | 4 / 2–3 |
| Longest quiet stretch, worst town | 11–25 / 13–30 min | 2 / 2 min |

(Ranges are across players.)

- **Frequency: the target is met and passed.** Something new comes in more than half of all minutes, and no town goes more than two minutes without one; the season's council, every three minutes, sets that ceiling. A town gets about 16 petitions and 19 councils an hour.
- **Spikes: not there.** It is a steady drip; three or more new decisions in one minute are rare. Auto-pause would stop the game every 1.5–2 minutes.
- Calling petitions are half of all petitions. Land never arose in any town.

### How much play matters

| Player (FL1) | Towns ok | People | Against no player, same site (better / worse by 5+) |
|---|---|---|---|
| none | 7 of 15 | 545 | |
| led (founders prepared, the attentive player's levers; petitions lapse) | 8 of 15 | 566 | +1.4 (8 / 5) |
| strict | 6 of 15 | 367 | −11.9 (0 / 6) |
| wise | 4 of 15 | 257 | −19.2 (4 / 7) |
| generous | 2 of 15 | 226 | −21.3 (1 / 7) |
| led_wise | 3 of 15 | 213 | −22.1 (1 / 9) |
| led_wise, callings turned down (FLD1) | 8 of 15 | 640 | +6.3 (7 / 6) |
| led_wise, release left alone (FLD2) | 4 of 15 | 209 | −22.4 (2 / 9) |
| led_wise, both (FLD3) | 11 of 15 | 719 | +11.6 (10 / 3) |

1. **Unanswered, FL1 is inert.** With the ladder off (FLD4), `none` and `led` towns match the baseline field for field in 30 of 30 towns.
2. **The ladder lifts families-lead towns** (it adds contentment on a rise, endurance on a higher rung, a draw for newcomers, and slower wear of goods): `none` 364 → 545 people (5 → 7 ok), `led` 495 → 566, `careless` 221 → 294. That narrows what leadership adds on its own (`led` over `none`: +8.7 people a town before, +1.4 now).
3. **The calling "yes" is a trap.** It moves a family off the land into a workshop (most often a carver's shop) in the first year or two, when a six-family town can't spare a food producer; food falls behind and the town empties. The card doesn't show the cost. `generous` lost 319 people against `none`, mostly in the four best towns.
4. **The wise player's autumn holdback cost a little** (FLD3 against FLD1: 79 people, 3 towns). Holding back never paid in these runs.
5. **`strict`'s loss is the 43 newcomer families it turned away** (−178 people): plain to see, and fair.
6. **Without the trap, good answers pay.** Homes for settlers and welcomes while food holds, relief while the stores can spare it, and backing work the town lacks: 719 people and 11 of 15 ok, against 545 and 7 with no player.
7. **The owner's test is not passed.** At one site, players spread by 17–20 people (standard deviation); one strong player across sites spreads by 33–40. Weak players spread less across sites (12–24) only because they fail everywhere. Play matters more than in the baseline (15), but for a good player the site still matters about twice as much.

## Decisions (the owner approved all eight, 2026-11-21)

1. **Default rules:** families lead again, with the player building the commons; the builder stays a choice. *Recommended: yes.*
2. **The rhythm:** one new petition every 2–3 real minutes, at most one or two open, councils each season plus turning points. *Recommended: yes, tuned after a playtest.*
3. **Auto-pause** on petitions and councils, with a setting. *Recommended: on by default.*
4. **The first petition kinds:** relief, land, work, newcomers. *Recommended: these four; others later.*
5. **Levers at councils:** the big levers are set at councils, still changeable anytime from the Community page. *Recommended: yes. Councils prompt; they don't lock.*
6. **Unanswered petitions** expire, and the family decides for itself. *Recommended: yes, so the game never waits on the player.*
7. **The home ladder** runs only in towns the player builds today *(done since: it runs in every town with a map)*. Turn it on where families lead too, as the measure of how each home lives. *Recommended: yes.*
8. **`feature/leadership-responses`:** keep it as a reference and don't merge it; its ask records and sidebar work may be reused. *Recommended: yes.*

## Next decisions for the owner (from the results)

9. **The calling trap.** (a) The family asks only when the town can spare it (it makes more food than it eats by that family's share): a "yes" is then always safe, so less of a decision. (b) Keep asking, and the card shows the cost ("they would leave the fields: the town would make about 15% less food, now 108% of what it eats"): a real choice, which a careless player can still get wrong. *Recommended: (b), with the wise stand-in reading the same numbers.* **Built as FL2, on by default, off with `no_calling_cost`; the owner's call is still open.**
10. **Spikes.** Non-urgent petitions (calling, land, settler, work) wait for the next council and are brought there together, so each season's council is a spike of two to four decisions; relief and newcomers still come as they arise. Auto-pause then only for councils and urgent petitions, about every three minutes instead of every 1.5–2. *Recommended: yes.* **Built as FL2, on by default, off with `fl1_petition_pacing`; the owner's call is still open.**
11. **The ladder where families lead** (decision 7) makes unled towns sturdier and narrows what leadership alone adds; with good answers the gap returns (+11.6 a town, more than the baseline's +8.7). *Recommended: keep it on.*
12. **Merging.** FL1 unanswered is inert and tested, but a playtest now would meet the calling trap and a pause every two minutes. *Recommended: build 9 and 10 on this branch as FL2, measure again (frequency, spikes, the owner's test), then merge on the owner's word.*
