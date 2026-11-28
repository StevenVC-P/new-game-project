# Standing policies, unlocked as the town grows (brief POL1, 2026-11-28)
Status: proposed

Owner direction (2026-11-28, verbatim): "as towns grow to higher tiers we can unlock new policies for players to automate resolutions. making allowing those polcies to get become increasing complex or addtional levers". The same day the owner approved FL3 (newcomers' petitions wait for the council), FL2 as the game's play once FL3 is measured, and an honest-cost card for every answer. FL3 is this brief's first step.

## The problem

- **Pauses still come too often, and they come from newcomers** (`docs/sprint/results/FL2_measure.md`). FL2 pauses every 2.5-2.8 real minutes against a target of 3 or more. Newcomer asks rose about 50% (0.55-0.84 a town-year). Spikes gather at councils only a little more than chance would (40-56% of spike months, where a third is chance).
- **At scale the player's answers reach fewer and fewer families.** The governor caps what the player sees: one urgent petition every 40 days, two open at once, three at each council (`EconomyBalance.PETITION_*`). At 20 people that covers most of what arises. At 100 or 500 people most petitions are never raised, or they lapse, and the family decides for itself. The player's stance ("we welcome newcomers while the stores hold") can't reach those families, and the mission's priority-6 question, "does it remain interesting as population grows?", has no answer yet.
- **The answers the wise stand-in gives are already rules** (`tests/sim/divergence_check.gd`, `choose_wisely`): welcome while food holds 30 days and no one is leaving, and so on. A player who has worked out a rule has to click it again every time. That is micromanagement, the mission's second question.

## The player's decision

A **policy** is a standing answer to one kind of petition. It answers only when conditions the player sets hold, and it reads the same numbers the petition's card shows. For example: "Welcome newcomers while the store holds 45 days of food, counting them, and no family is thinking of leaving; otherwise bring it to me."

- **What the player decides:** which kinds to put under a rule, the thresholds, and what happens when the conditions fail: "bring it to me", or, from Village on, the other answer. The player revisits all of this at councils.
- **How often:** at each unlock (twice or three times a playthrough, a spike); at the council when a policy has misfired (a spike of one or two items); and lightly, when a policy passes the player a case it can't decide (the hard cases only).
- **What the right answer depends on:** the site, the season and the town's culture. A threshold that is safe on rich land starves a town on poor land. A policy is blind to everything outside its conditions (a bad harvest coming, a toolmaker about to leave, who the newcomer is), so circumstances can make it wrong. That blindness is the decision: a tight rule passes more cases to the player, and a loose rule spares the player's attention and risks the town.
- **What families do on their own:** what they do now. A policy only picks one of a petition's existing answers. A petition no one answers still lapses, and the family goes on as it would have (decisions 1-8 hold).

## How it works

1. **Readings.** Each petition kind gets one function, `TownPetitions.get_reading(city, record) -> Dictionary`. It returns the numbers its card shows (the honest-cost card, approved 2026-11-28), and policies test those same numbers. The card and the rule can't disagree. Readings per kind:
   - newcomer: food days in store counting the family, families considering leaving, empty houses, days the family has lived here, its work;
   - settler: food days, timber in store against a home's cost, families considering leaving;
   - relief: the community's food after giving, in days of the town's eating;
   - work: the shortage (`FamilyInitiative.get_shortage`), and whether the backer's own work is essential;
   - calling: FL2's `get_calling_cost` (good, food after as a share of what the town eats, covered).
2. **A petition arises as now.** The same scans run at the same cadence. Before a record opens, `TownPolicies.decide(city, record)` runs:
   - conditions met: the policy answers through `TownPetitions.answer` (same effects, same trust and memory), and the answer goes into the policy log;
   - conditions not met and the fallback is "bring it to me": the record opens as a normal petition, and the card adds "Your rule on newcomers doesn't decide this one: food would hold 28 days, the rule asks for 45";
   - conditions not met and the fallback is the other answer (Village and above): the policy gives that answer and logs it.
3. **No pause and no card.** A policy's answer doesn't raise `city.decisions_opened`, so `main.gd`'s `pause_for_new_decision` doesn't fire. It shows as a one-line notice that doesn't pause the game ("The welcome rule took in the Ashfords: food now 52 days"). The governor's gap and caps exist to protect the player's attention. A policy's answers don't count toward them, so the player keeps the full allowance for what the policy passes up. `REPEAT_DAYS` still holds per family and kind.
4. **Remembered as the player's.** `answer()` already writes `HouseholdMemory.experience` and `TownSocial.adjust_trust`, and the family can't tell a rule from a reply. A refusal by rule is a refusal. Culture pushes back through what exists: trust, lessons, `judge_distribution` (GAME_VISION, Government, Laws, And Policy).
5. **Misfires bring the policy back to the player.** `POLICY_REVIEW_DAYS` (60) after each answer by rule, a monthly check reads the outcome the rule guarded against:
   - a welcome or a new home, followed by food falling below the rule's own threshold or a family starting to consider leaving;
   - relief given, followed by the community's food falling below the floor, or the family leaving anyway;
   - relief refused or a newcomer turned away by fallback, followed by that family dying or leaving in hardship.

   A misfire is flagged. At the next council the policy comes up for review, as a card: keep it, change a threshold one step, or suspend it. At most `POLICY_REVIEWS_MAX` (2) reviews come up a council. Nothing adjusts itself, and no rule is suspended without the player.
6. **The council report.** The council card and the Community page get a Policies section. It lists each policy, the tier that unlocked it, and last season's tally: answered yes N, no M, passed to you K, misfires F, with the readings at the time and now. This is where policy review happens, so councils become the spike.

### FL3: newcomers wait for the council (approved; first step)

- On arrival (`TownPetitions.on_arrival`) the family is noted in a new list, `city.newcomers_waiting` (id and day), and nothing opens. At the council `gather_for_council` brings each newcomer still in town. NEWCOMER goes first in `COUNCIL_KINDS`, so newcomers aren't crowded out, within `PETITION_COUNCIL_MAX` (3). A newcomer not brought stays, as an unanswered one does now.
- The card is honest about the wait: "has lived here 40 days and works the east field; turned away, they leave at once, their house stands empty and their work goes to whoever takes it up." The answers and their effects are unchanged (`turn_away`, welcome's +1 contentment and trust).
- The pauses left outside councils come from relief (0.3-0.5 a town-year). With POL1a's relief rule, those go too.
- Meta `fl1_newcomers_on_arrival` restores FL2. FL3 is on by default in the sprint build, as the owner approved. Under `fl1_petition_pacing` the FL1 behaviour holds.

### Policies by tier

The tiers that exist (`SettlementStage`, `docs/SETTLEMENT_GROWTH_SCALE_MODEL.md`):
- **Founding Camp:** until every family is housed, about day 35.
- **Hamlet:** about 4-9 households.
- **Village:** 10+ households, a family formed here, a clean season, a winter survived; about 10-30 households, 40-150 people.
- **Early Town:** defined in the model as direction only, and not in code. Exit from Village: 30+ households, several second-generation households across two trades, and soft needs met for a year; about 30-60 households, 150-300 people.

Nothing above Early Town is named or defined anywhere in the repo. GAME_VISION reaches cities of a million, and SCALE1 should show what those tiers need before anyone names them. Titles never drop back (owner, 2026-10-19), so a declining village keeps its policies.

| Tier | Unlocks | Why this tier |
|---|---|---|
| Camp | none | Every family is a founder. The first answers should be personal, and they teach the player what the readings mean. |
| Hamlet (POL1a) | **Newcomers:** welcome while food days ≥ D (30/45/60/90) and no one is leaving. **Homes for settlers:** build when food days ≥ D and timber covers a home with W to spare. **Relief:** give while the community keeps ≥ D days after giving. One reading each; the fallback is always "bring it to me". | The model's hamlet job is "absorb the first newcomers" and get through the first winter. Arrivals are the pause FL2M found. A rule can say yes; the no stays the player's. |
| Village (POL1b) | Conditions on up to three readings (AND). Fallback may be the other answer. **Relief with a budget:** up to B days of the town's eating a season, shared by all relief answers, shown as spent and left. **Backing work the town lacks:** back when the shortage is ≥ X and the backer's own work isn't essential. **Callings by the cost card:** build when food after is ≥ 110%, or the good is covered. **A newcomer quota:** at most N a year. | The village's pressures are several at once (housing, succession, goods). Petitions start to outrun the governor, and the Speaker arrives here. Spending from the stores needs a limit the player sets. |
| Early Town (POL1c) | **Delegation to the Speaker:** a kind is answered by `TownRegard.get_speaker` through its own scored choice, by its values and ties (the bias of `speaker_stance`: helpers, hardship, kin), with reasons and seeded noise (`FamilyInitiative.get_noise`). The town judges the answers as it judges the Speaker's grants now. **Priorities across kinds:** one stores budget shared by relief, backing and homes, spent in the order the player sets. **Culture-reading conditions:** welcome a newcomer whose defining values the town holds weakly, or strongly (`CultureValues.get_defining_values`); refuse relief to families judged hoarders (`TownRelease.get_stance`). | The model's town shift is "priority tools replacing direct assignment". There are too many families to answer singly. Delegating trades control for attention, and the Speaker's bias is the new risk the player manages. |

## Systems it touches

- **New `scripts/domain/town_policies.gd` (`TownPolicies`).** It holds `decide`, the log, the misfire check, `get_unlocked(city)` (from `SettlementStage.stage`), the council lines, and `is_on` (meta `pol1a_policies`).
- **`TownPetitions`:**
  - `get_reading` per kind, and cards drawn from it (honest-cost lines for every kind);
  - a hook in `open()`'s callers: `advance_day`, `on_arrival`, `gather_for_council`, `on_settler_blocked`;
  - FL3's `newcomers_waiting`;
  - `answer()` unchanged.
- **`City`:**
  - `policies: Dictionary` (kind → {answer, conditions, otherwise, set_day, suspended});
  - `policy_log: Array` (the last two seasons, at most `POLICY_LOG_MAX` entries, plus per-kind tallies in `petition_counts` as `"newcomer:welcome:policy"`);
  - `newcomers_waiting: Array`.

  These are plain domain fields, so they save automatically (`docs/SAVED_GAMES.md`). Add them to the `WATCHING` list in `tests/town_petitions_validation.gd`.
- **`SettlementStage`.** POL1c needs an `EARLY_TOWN` stage (read-only, the model's provisional conditions). That is an owner call, below.
- **`TownRegard` / `TownSocial`:** POL1c only. The Speaker's choice reuses the existing stance and `judge_distribution`.
- **UI:**
  - `main.gd` gets only the action for setting a policy (`apply_city_action`) and the notice, with no logic. High-risk file: a view-switching click calls `set_input_as_handled()`.
  - The Community page gets a Policies section.
- **Numbers in `economy_balance.gd`** (new "Policies" section): threshold steps, `POLICY_REVIEW_DAYS`, `POLICY_REVIEWS_MAX`, `POLICY_LOG_MAX`, budget steps, quota steps.
- **Goods:** no new flows. Relief still moves food through `TownLedger` shares in `answer()`.

## Scale

- **Per family:** nothing new is simulated. A policy decision is O(1) per petition record and reads town totals the card computes anyway.
- **The scans are unchanged:** relief weekly over households, the rest monthly or at councils, O(households) as now.
- **The misfire check** is monthly, over a bounded log. So the extra cost per day is negligible at 20, 200 and 2,000 households.
- **What changes with size is coverage.** Under a policy, more of the petitions that arise get the player's answer, not a lapse. Readings use the record's people (`total_population`), never "one family", so the rule still reads correctly if a record later stands for a group (Phase 4 is off-limits and untouched).
- **The tally keeps distributions:** how many answered each way, by tier and kind, not one average.

## Grounding

These are village by-laws and the parish poor law.
- English open-field villages made standing by-laws in their own courts on gleaning, pasture and admitting outsiders. Ault, *Open-Field Farming in Medieval England: A Study of Village By-laws* (1972).
- The Poor Relief Act 1601 put relief in the hands of yearly overseers spending a parish rate. That is relief with a budget, delegated to an office.
- The Settlement Act 1662 let a parish remove a newcomer "likely to be chargeable" within 40 days of arrival. That is a standing newcomer rule, read on one condition, and it was famously blind to circumstance.

The tier order (personal answers, then by-laws, then offices with budgets) follows that history. The thresholds themselves are a game convention, set in steps around the wise stand-in's measured rules (30 and 45 days).

## First milestone: FL3 + POL1a

- **FL3**, as above. It is on in the sprint build, and `fl1_newcomers_on_arrival` turns it off.
- **POL1a**, behind `pol1a_policies` and off by default. It covers:
  - the three Hamlet policies, each with fallback "bring it to me";
  - readings and honest-cost cards for newcomer, settler and relief;
  - the log, misfire reviews at councils, the council card's Policies lines, the Community page section and the non-pausing notice.
- **Tests:**
  - with no policy set, the run is field-for-field identical to FL3 (the inert check, as FL1's);
  - each policy answers, falls back and logs;
  - a misfire produces a review card at the next council;
  - a save made mid-season with policies, a log and waiting newcomers comes back identical (the `save-determinism-auditor` agent before merge).
- **POL1b and POL1c** come after POL1a is measured. Each has its own meta (`pol1b_policies`, `pol1c_policies`).

## Measures (targets fixed before running)

**Runs and stand-ins.** Matched runs as FL2M: 5 sites × 3 starts, 5 years, ordinary, `--compact=shared`, attention logs, same seeds. Stand-ins in `divergence_check.gd`:
- `none` (rerun on this commit, which FL2M asked for);
- `wise`;
- `policy`: at each unlock it sets the policies to wise's rules, answers what is passed up as wise does, and at a misfire review tightens one step;
- `policy_only`: the same rules, with nothing passed up answered;
- `careless_policy`: loose thresholds, welcome and give at 0 days.

The attention observer must count policy answers and passed-up petitions apart from player decisions.

**FL3 alone, against FL2 (FL2a's numbers):**
- pauses at most one per 3.0 minutes, median across towns;
- at least 60% of spike minutes fall at councils;
- minutes with a new decision for the player at least 33% (the owner's "one in two or three");
- longest quiet stretch at most 5 minutes;
- towns ok and people for wise not worse by more than 1 town or 5% (the paired sign test reported).

**POL1a (`policy` against `wise`):**
- between councils, pauses at most one per 4 minutes;
- player-facing decisions at least 3 per 10 minutes (not autopilot);
- at least 70% of them at councils;
- policies answer at least half of the petitions that arise in Hamlet;
- `policy` within 1 town ok and 90% of the people of `wise`;
- `careless_policy` at least 5 people a town below `policy` (the setting matters);
- misfire reviews present (at least 1 per 3 town-years among strained sites) but at most 2 per council.

**By size**, binned by households (≤8, 9-15, 16-30, 30+):
- player-facing decisions per 10 minutes stay within 3-8 in every bin;
- the share of petitions answered (by player or policy) against lapsed rises with size under `policy`.

**Costs to watch:** day cost within 5%, invariant violations 0, and repeats identical.

## Owner calls

1. **What unlocks a policy:** the earned title, which never drops, or current conditions. The model says "mechanics key off actual size and conditions, never the title". *Recommended: the title.* A policy changes no outcome by itself (it answers as the player would). Losing rules as a town shrinks would add clicks exactly when it struggles.
2. **Early Town in code** (needed for POL1c), with the model's provisional exit conditions as a read-only stage. *Recommended: yes, when POL1c starts.* Tiers above it wait for SCALE1 evidence before they are named.
3. **Hamlet rules say only yes.** "Otherwise turn away" or "otherwise refuse" arrives at Village. *Recommended: yes.* At Hamlet the player sees every refusal, so policy can't become autopilot early. This is the brief's choice; flag it if you'd rather allow both answers from the start.

## Risks and the cheapest check

- **Riskiest: towns don't reach the tiers.** FL2a's median town has 20.5 people. TOOLS1 caps balanced towns at 25-39, and Village needs 10 households, so POL1b and POL1c may be measured on few towns, and the size bins of 100 and 500 people may be empty. *Check before building POL1b:* tally `SettlementStage.stage` and households at years 2 and 5 in the FL2a logs, or rerun 15 towns with the stage printed. If under a third reach Village, measure POL1b on the towns that do, plus TOOLS1's fixed build. For the 100 and 500 rhythm, use SCALE1's grown towns.
- **Too quiet between councils.** With FL3 and a relief rule, almost nothing pauses between councils, and minutes with a decision could drop below a third. *Check:* FL3's measure alone, before POL1a. The light decisions left between councils are the passed-up hard cases and building the commons.
- **The policy only copies wise.** If `policy` equals `wise`, the decision lives only in the threshold. `careless_policy` against `policy` tests whether setting a rule matters. If they don't separate by 5 people a town, the readings are too coarse.
- **FL3 turns away a family that has lived here a season.** The effect is the same, but it reads harsher. The card says so. If playtests find it cruel rather than hard, the option is a Hamlet rule answered on arrival, which POL1a's newcomer policy already is.
