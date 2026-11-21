# Families Lead, You Play

**Status: FL1 built (2026-11-21) on `feature/families-lead-play`, unmerged.** The owner approved the proposal ("I like that") with all eight recommendations, and asked for a playtest by stand-in players of how often a player decides and how much play matters: see What FL1 built and Results.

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

1. **Families lead by default again**, with the player building the commons. The builder stays a Town rules choice.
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

- **Families lead by default again** (`main.gd`, `families_lead_by_default`; `-- --builder` for the builder). Town rules offers both, and a setting for auto-pause.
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
- **Stand-in players** (`tests/sim/divergence_check.gd`): generous (yes to every petition), strict (no to every one), wise (answers by the town's state; at the autumn council holds back stores for winter and releases them in spring; takes up a wisdom), and led_wise (led, answering as wise). `tests/sim/summarize_play.py` makes the tables.

## Decisions for the owner

1. **Default rules:** families lead again, with the player building the commons; the builder stays a choice. *Recommended: yes.*
2. **The rhythm:** one new petition every 2–3 real minutes, at most one or two open, councils each season plus turning points. *Recommended: yes, tuned after a playtest.*
3. **Auto-pause** on petitions and councils, with a setting. *Recommended: on by default.*
4. **The first petition kinds:** relief, land, work, newcomers. *Recommended: these four; others later.*
5. **Levers at councils:** the big levers are set at councils, still changeable anytime from the Community page. *Recommended: yes. Councils prompt; they don't lock.*
6. **Unanswered petitions** expire, and the family decides for itself. *Recommended: yes, so the game never waits on the player.*
7. **The home ladder** runs only in towns the player builds today. Turn it on where families lead too, as the measure of how each home lives. *Recommended: yes.*
8. **`feature/leadership-responses`:** keep it as a reference and don't merge it; its ask records and sidebar work may be reused. *Recommended: yes.*
