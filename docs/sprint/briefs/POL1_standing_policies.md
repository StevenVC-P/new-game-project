# Standing policies, unlocked as the town grows (brief POL1, 2026-11-28)
Status: proposed, revised the same day with the owner's answers

**Owner direction (2026-11-28, verbatim):**
- "as towns grow to higher tiers we can unlock new policies for players to automate resolutions. making allowing those polcies to get become increasing complex or addtional levers".
- "the point of the policy setting is to shift the player's active play to the new problems."

**The owner also approved, the same day:**
- FL3: newcomers' petitions wait for the council. FL3 is this brief's first step.
- FL2 becomes the game's play once FL3 is measured.
- An honest-cost card for every answer.
- No single best setting, only "best settings for this situation / this playthrough".
- Each higher-tier policy needs the institution behind it.

## The problem

- **Pauses still come too often, and they come from newcomers.** FL2 pauses every 2.5-2.8 real minutes, against a target of 3 or more (`docs/sprint/results/FL2_measure.md`). Newcomer asks rose about 50%. Spikes gather at councils only a little more than chance would.
- **At scale the player's answers reach fewer and fewer families.**
  - The governor caps what the player sees: one urgent petition every 40 days, two open at once, three at each council (`EconomyBalance.PETITION_*`).
  - At 20 people that covers most of what arises. At 100 or 500 most petitions are never raised, or they lapse.
  - So the mission's priority-6 question, "does it remain interesting as population grows?", has no answer yet.
- **The wise stand-in's answers are already rules** (`tests/sim/divergence_check.gd`, `choose_wisely`). A player who has found a rule has to click it every time, which is micromanagement.
- **The deeper reason (owner):** the old problems have to be settled so the player's attention can move to the new ones a growing town brings. These are water, sickness, fire, congestion (`docs/sprint/briefs/URB1_urban_pressures.md`), and industries' supply (`docs/sprint/briefs/IND1_industries.md`).
  - Policies settle the petitions a town has outgrown.
  - Policies can't solve the new problems. Those stay the player's active play: where homes and wells go, what to build in stone, which chain to back, where the second store goes.

## The player's decision

A **policy** is a standing answer to one kind of petition. It answers only when the conditions the player sets hold, and it tests the same numbers the card shows. For example: "Welcome newcomers while the store holds 45 days of food, counting them, and no family is thinking of leaving; otherwise bring it to me."

- **What the player decides:**
  - which kinds of petition go under a rule;
  - the thresholds;
  - what happens when the conditions fail: "bring it to me", or, from Village, the other answer.

  It is set once at an unlock, and revisited when a council or a misfire says it may be wrong.
- **No single best setting.** The right rule depends on the site, the season and the playthrough the player is running (an open town or an insulated one, below). A policy is blind to everything outside its conditions, so circumstances can make it wrong.
  - A tight rule passes more cases to the player.
  - A loose rule spares attention and risks the town.
- **What families do on their own:** what they do now. A policy picks one of a petition's existing answers. An unanswered petition still lapses, and the family decides for itself (decisions 1-8 hold).

## How it works

1. **Readings.** Each kind gets one function, `TownPetitions.get_reading(city, record) -> Dictionary`. It returns the numbers its honest-cost card shows, and policies test those same numbers, so the card and the rule can't disagree.
   - Newcomer: food days counting the family, families considering leaving, empty houses, days lived here, its work, its defining values.
   - Settler: food days, timber against a home's cost, families considering leaving.
   - Relief: the community's food after giving, in days of the town's eating.
   - Work: the shortage (`FamilyInitiative.get_shortage`), and whether the backer's own work is essential.
   - Calling: FL2's `get_calling_cost`.
2. **Petitions arise as now.** The same scans run at the same cadence. Before a record opens, `TownPolicies.decide(city, record)` runs:
   - **Conditions met:** it answers through `TownPetitions.answer`, with the same effects, trust and memory, and logs the answer.
   - **Conditions not met, fallback "bring it to me":** the petition opens as normal, and the card says why the rule didn't decide it: "food would hold 28 days, your rule asks for 45".
   - **Conditions not met, fallback the other answer (Village and above):** the rule gives that answer and logs it.
3. **No pause, no card.**
   - A rule's answer doesn't raise `city.decisions_opened`, so `pause_for_new_decision` (`main.gd`) doesn't fire.
   - It doesn't count toward the governor's gap or caps.
   - `REPEAT_DAYS` still holds per family and kind.
   - It shows as one notice that doesn't pause the game: "The welcome rule took in the Ashfords: food now 52 days".
4. **Remembered as the player's.** `answer()` already writes `HouseholdMemory.experience` and `TownSocial.adjust_trust`, and a family can't tell a rule from a reply. Culture pushes back through what exists: trust, lessons, `judge_distribution` (GAME_VISION, Government, Laws, And Policy).
5. **Misfires bring one rule back.** `POLICY_REVIEW_DAYS` (60) after each answer by rule, a monthly check reads the outcome the rule guarded against:
   - a welcome or a new home, followed by food falling below the rule's own threshold or a family starting to think of leaving;
   - relief given, followed by the community's food falling below the floor, or the family leaving anyway;
   - a refusal or turning away by fallback, followed by that family dying or leaving in hardship.

   A misfire raises a notice, and the rule comes up for review at the next council: keep it, change it a step, or suspend it. At most `POLICY_REVIEWS_MAX` (2) come up a council. Nothing adjusts itself.
6. **When an institution is lost, its rules pause.** A storehouse burned (URB1c) or a Speaker removed stops the rules that need it. Their petitions come back to the player, and the council says why. That is a spike of management, and it comes from fragility (prosperity is not resilience).

### FL3: newcomers wait for the council (approved; first step)

- **On arrival** (`TownPetitions.on_arrival`) the family is noted in `city.newcomers_waiting` (id and day), and nothing opens.
- **At the council**, `gather_for_council` brings each newcomer still in town. NEWCOMER goes first in `COUNCIL_KINDS`, within `PETITION_COUNCIL_MAX` (3). A newcomer not brought stays, as an unanswered one does now.
- **The card is honest about the wait:** "has lived here 40 days and works the east field; turned away, they leave at once, their house stands empty and their work goes to whoever takes it up." The answers are unchanged.
- **The pauses left outside councils** are relief (0.3-0.5 a town-year), and POL1a's relief rule can take those too.
- **Switches:** on in the sprint build. Off with `fl1_newcomers_on_arrival`. FL1's behaviour holds under `fl1_petition_pacing`.

## Tiers: what unlocks, what it needs, and where the freed attention goes

**The rule (owner):** a tier's policies unlock when the next layer of problems arrives, problems policies can't solve. Concretely, a tier's policies unlock on the first day both of these hold:
- the town holds that tier's title (`SettlementStage`);
- a new-problem signal of that tier is read.

The unlock is announced at the next council: "The village faces new troubles; its old ones can now be settled by by-law". Where a signal's system is still behind a switch that is off, a signal that already exists stands in, so the unlock never waits on unbuilt work.

**Tiers that exist** (`SettlementStage`, `docs/SETTLEMENT_GROWTH_SCALE_MODEL.md`):
- **Camp:** until every family is housed, about day 35.
- **Hamlet:** about 4-9 households.
- **Village:** 10+ households, a family formed here, a clean season and a winter survived.
- **Early Town:** in the model only. Exit from Village: 30+ households, several second-generation households across two trades, and soft needs met for a year.

Nothing above Early Town is named anywhere in the repo. SCALE1 should show what those tiers face before anyone names them.

| Tier | Signal: new problems arrive | Policies unlock | Institution each needs | The freed attention goes to |
|---|---|---|---|---|
| Camp | none | none; the first answers are personal and teach the readings | none | shelter, the first fields, the first winter's food |
| Hamlet (POL1a) | Every family housed (the title). Shelter is solved, and the winter buffer and tools begin. | **Newcomers:** welcome while food days ≥ D. **Homes for settlers:** build while food ≥ D and timber covers a home. **Relief:** give while the community keeps ≥ D days. One reading each, and the rule only says yes. | the gathering (`TownSocial`, from founding); relief also needs a compact, as `find_relief` does now | Tools and upkeep (TOOLS1-2). Clothing from wool and cloth (IND1a). A road out to traders. A well first on dry or coastal sites (URB1a). |
| Village (POL1b) | Title plus one of these: a family walks past `WATER_TIME_CAP`'s half for water (URB1a), a workshop short of an input (IND1 market buying), a soft need the town's makers can't meet (IND1a). Stand-ins that already exist: the first succession (chronicle), or `TownLogistics.get_travel_share` ≥ 0.25. | Conditions on up to three readings. A fallback can give the other answer. A **newcomer quota** (N a year). **Backing work** the town lacks. **Callings by the cost card.** **Relief with a budget** (B days of the town's eating a season). | Multi-condition rules, the "no" fallback, the quota, backing and callings: a **meeting hall**, the commons where by-laws are kept (new common work, below). Relief budget: a **storehouse** standing (exists), paid from what it holds. | Wells and where homes go (URB1a). Jars, spoilage and the store (IND1b). Stone and clay chains. Succession. Workshops' supply. |
| Early Town (POL1c) | Title plus one of these: sick days from fouled water (URB1b), the first fire (URB1c), the store walk or traffic past a threshold (URB1d). Stand-in that exists: travel share ≥ 0.4. | **Delegation to the Speaker:** a kind answered by `TownRegard.get_speaker`'s own scored choice (values, ties, `speaker_stance`, seeded noise). **One stores budget** shared across relief, backing and homes, in an order the player sets. **Culture-reading conditions:** a newcomer's defining values against the town's (`CultureValues.get_defining_values`); refusing relief to hoarders (`TownRelease.get_stance`). | Delegation: an appointed **Speaker** (exists, from Village); delegated kinds return to the player while there is none. Shared budget: the meeting hall and a storehouse. Culture conditions: the meeting hall and a **held wisdom** (`GuidingWisdom`); a town can only screen by "our ways" once it has named them. | Sickness and latrines (URB1b). Fire: stone, spacing, the watch (URB1c). A second store, roads and districts (URB1d). Longer chains (leather, smoking, milling). |

- **The meeting hall** is the one new institution. It is a common work the player builds (listed in `FAMILIES_LEAD_PLAY.md`'s commons): a building type through `TownConstruction`, with cost in `economy_balance.gd`. Its only role is to hold the village's by-laws, so it adds no new effect on families.
- **Grounding:** English villages made by-laws in their own courts, which needed a court to meet (Ault, *Open-Field Farming in Medieval England: A Study of Village By-laws*, 1972). The Poor Relief Act 1601 gave relief to yearly overseers spending a parish rate: a budget and an office. The Settlement Act 1662 let a parish remove a newcomer "likely to be chargeable" within 40 days: a one-condition rule, blind to circumstance. Thresholds are a game convention, set in steps around the wise stand-in's measured rules (30 and 45 days).

**Earned title or current conditions?** *Recommendation: once unlocked, a tier's policies stay unlocked (earned).* Its institutions are read live: a rule whose storehouse, meeting hall or Speaker is gone pauses until it is rebuilt or reappointed.
- Why earned: the new problems that justified the unlock don't go away when a town shrinks. Taking rules away from a declining town would hand it old petitions exactly when its attention is needed most.
- Why the institutions are live: they carry the fragility the vision asks for.
- This stays open for playtesting. The meta `pol_unlock_by_conditions` lets the two be compared.

## Open or closed: no single best setting

The newcomer rule is the playthrough's biggest standing choice. Both directions must pay, through systems that exist.

**Open: fast growth, a culture the player steers less.**
- More hands and households: arrivals are the hamlet's main growth (growth model). Village and its problems come sooner.
- Newcomers bring values from the seeded regional culture (`HouseholdMigration`), so value entropy rises. The founders' values are diluted at each family formation, because gaps fill from the settlement's own mix (CULTURE_AND_VALUES_MODEL, How Culture Changes).
- More draw stances (hoarders and proud, `TownRelease.get_stance`).
- Newcomers arrive with few ties, so the player's appeals reach a smaller share of the town.

**Closed: slow growth, an insulated culture the player's levers move.** Growth comes from births and family formation alone, which is slow by design. In exchange:
1. **Heed.** `FamilyInitiative.get_receptiveness` rises with trust, with respected voices the family is well disposed to (ties built over years), and with the Speaker's lead. A closed town's families have those ties, so the priority and wisdom appeals move more of them.
2. **Wisdom becomes culture.** Children inherit 70-85% of their parents' values, and the town's own mix fills the gaps. Lessons that bear a held wisdom out carry weight (`GUIDING_WISDOM.md`). Undiluted, the founders' values and the held wisdoms compound.
3. **Predictable stances and aid.** A founding culture of common stores keeps the compact and giving back working as chosen. We Endure Together's help and amends in disputes run among families with long ties.
4. **Fragility stays.** Fewer families means fewer hands, and a single critical supplier is more likely.

**Small additions:**
- (a) **A read-only "heed" reading:** the town's mean receptiveness to the priority, with the founders'-values share, on the council page and in the chronicle. This makes the payoff visible.
- (b) **Optional: the culture model's Policy Reactions** for the newcomer rule ("Open the town to migrants": Welcoming and Charitable approve, Clannish and Proud resist), as small trust changes. It is a new effect, so it is an owner call (below).

## Where policies live (menus)

Policies are settings the player returns to when a change is needed. They are never always on screen.

- **One home: Community page → Policies.** Rows are grouped by tier: Hamlet rules, Village by-laws, Town offices. Each row has three things:
  - the kind, with its rule in one line ("Welcome while food ≥ 45 days, else ask me");
  - its state: active, suspended, paused for want of an institution, or locked, with what unlocks it ("needs Village and a meeting hall");
  - last season's tally: yes N, no M, passed to you K, misfires F.

  Locked rows show the road ahead without asking anything.
- **Opening a row** shows its detail: steppers for each condition, the fallback, the last two seasons' answers with their readings then and now, and any misfire's reason. Changes take effect at once (councils prompt, they don't lock: decision 5).
- **The council card** gets one line, "Policies: 3 active, 1 to review". It gets a **Review policies** button only when something is to review, which opens Policies filtered to those rules. A new unlock adds one line, once.
- **A misfire notice** (doesn't pause) has **Open this rule**, which opens that rule's detail directly (`{"action": "show_policy", "kind": ...}`).
- **A passed-up petition card** says why its rule didn't decide it, with a small "Open the rule" link.
- **`main.gd`** gets only the actions (`apply_city_action`), and a view-switching click calls `set_input_as_handled()`. All logic stays in `TownPolicies`.

## Systems it touches

- **New `scripts/domain/town_policies.gd` (`TownPolicies`).** It holds:
  - `decide`;
  - the log, the misfire check and its reviews;
  - `get_unlocked`, which reads the title, the signals and the institutions;
  - the council lines and the heed reading;
  - `is_on` (meta `pol1a_policies`).
- **`TownPetitions`:**
  - `get_reading` per kind, and honest-cost lines for every kind;
  - the hook before each `open()`;
  - FL3's waiting list.
- **`City`:**
  - `policies: Dictionary` (kind → {answer, conditions, otherwise, set_day, suspended});
  - `policy_unlocked: Dictionary` (tier → day);
  - `policy_log: Array` (two seasons, at most `POLICY_LOG_MAX`; tallies in `petition_counts` as `"newcomer:welcome:policy"`);
  - `newcomers_waiting: Array`.

  These are plain domain fields, so they save automatically (`docs/SAVED_GAMES.md`). Add them to `WATCHING` in `tests/town_petitions_validation.gd`.
- **Buildings:** a `meeting_hall` building type (POL1b), through `TownConstruction`.
- **`SettlementStage`:** POL1c needs `EARLY_TOWN`, read-only, from the model's conditions.
- **`TownRegard` and `TownSocial`:** POL1c's Speaker choice.
- **`economy_balance.gd`**, a new "Policies" section: threshold steps, signal thresholds, `POLICY_REVIEW_DAYS`, `POLICY_REVIEWS_MAX`, `POLICY_LOG_MAX`, budget and quota steps, the meeting hall's cost.
- **Goods:** no new flows. Relief still moves food through `TownLedger` in `answer()`.

## Scale

- **Per family:** nothing new is simulated. A decision is O(1) per record, from totals the card computes anyway.
- **Scans and checks:** the scans are unchanged. The misfire and signal checks are monthly and bounded. The cost per day is negligible at 20, 200 and 2,000 households.
- **What grows with size is coverage.** More of the petitions that arise get the player's answer instead of lapsing.
- **No one-family assumption:** readings use the record's people, never "one family" (Phase 4 is untouched).
- **Tallies keep distributions** by tier and kind.

## First milestone: FL3 + POL1a

- **FL3**, as above: on in the sprint build.
- **POL1a**, behind `pol1a_policies`, off by default. It covers:
  - the three Hamlet rules, each with fallback "bring it to me";
  - readings and honest-cost cards for newcomer, settler and relief;
  - the log, misfire reviews, the Policies section with its rows and detail, the council line and the notices;
  - the read-only heed and founders'-values readings.
- **Tests:**
  - with no rule set, the run is field-for-field identical to FL3;
  - each rule answers, falls back and logs;
  - a misfire produces a review card;
  - a save made mid-season with rules, a log and waiting newcomers comes back identical (the `save-determinism-auditor` agent before merge).
- **Next:** POL1b (`pol1b_policies`: the meeting hall and the village by-laws), then POL1c (`pol1c_policies`).

## Measures (targets fixed before running)

**Runs and stand-ins.** Matched runs as FL2M: 5 sites × 3 starts, 5 years, ordinary, `--compact=shared`, attention logs, same seeds. Stand-ins in `divergence_check.gd`:
- `none`, rerun on this commit;
- `wise`;
- `policy`: at each unlock it sets wise's rules, answers what is passed up as wise does, and tightens a rule one step at a misfire;
- `policy_only`: the same rules, answering nothing passed up;
- `careless_policy`: welcome and give at 0 days;
- `policy_open`: welcome at 0 days, homes at 30;
- `policy_closed`: turns every newcomer away, by hand at Hamlet and by fallback from Village.

The attention observer counts rule answers and passed-up petitions apart from player decisions.

**FL3 against FL2a:**
- pauses at most one per 3.0 minutes (median);
- at least 60% of spike minutes at councils;
- at least 33% of minutes with a new player decision;
- quiet stretches of 5 minutes at most;
- wise not worse by more than 1 town ok or 5% of people (paired sign test reported).

**POL1a (`policy` against `wise`):**
- between councils, pauses at most one per 4 minutes;
- at least 3 player decisions per 10 minutes, at least 70% of them at councils;
- rules answer at least half of the hamlet's petitions;
- `policy` within 1 town ok and 90% of the people of `wise`;
- `careless_policy` at least 5 people a town below `policy`;
- misfire reviews present, but at most 2 a council.

**Attention shifts to new problems.** In the minutes after an unlock, the share of the player's acts that are building commons or other new-layer acts (wells, storehouses, roads, land plans, from `agency_measures`) rises against the same towns without policies. Target: +25% or more.

**Open against closed (year 5):**
- open has at least 20% more people and households;
- closed keeps a founders'-values share at least 0.15 higher and value entropy at least 0.3 bits lower (`agency_measures`' `value_entropy`; the founders'-values share is a small harness addition: the share of the town's value holdings that the founders held);
- closed's mean heed is higher;
- **No single best:** neither has more towns ok on every site kind. If closed loses everywhere, the insulated payoff isn't real yet, and addition (b) or another lever is needed. That is a finding, not something to tune.

**By size** (households ≤8, 9-15, 16-30, 30+):
- player decisions per 10 minutes stay within 3-8;
- the share of petitions answered rather than lapsed rises with size under `policy`.

**Costs:** day cost within 5%, 0 invariant violations, repeats identical.

## Owner calls

1. **Policy Reactions for the newcomer rule** (culture model's table): families with Welcoming or Charitable values approve an open rule, and families with Clannish or Proud values resist it, as small trust changes. It is a new effect beyond the answers. *Recommended: build it behind its own meta and run it only if `policy_closed` shows no payoff without it.*
2. **The meeting hall** as POL1b's new common work. *Recommended: yes.* It is the one institution the tiers lack, and it is already in the commons the player builds.
3. **Early Town in code** (POL1c), with the model's provisional conditions. *Recommended: yes, when POL1c starts.*

Resolved here, for playtesting to confirm:
- An unlock stays unlocked, while institutions are read live.
- Hamlet rules only say yes.

## Risks and the cheapest check

- **Riskiest: towns don't reach the tiers.** FL2a's median town has 20.5 people, and TOOLS1 caps balanced towns at 25-39. The owner leaves this to design and playtesting; TOOLS2's fixes and PERF1 are under way. *Check kept, before building POL1b:* tally `SettlementStage.stage` and households at years 2 and 5 in the FL2a logs, or rerun 15 towns with the stage printed. If under a third reach Village, measure POL1b on those that do and on TOOLS2's build. Take the 100 and 500 bins from SCALE1's grown towns.
- **Closed is only worse.** FL1's strict lost 178 people from turning newcomers away, and nothing has yet shown an insulated payoff. *Check:* `policy_closed` against `policy_open` on the measures above, before POL1b.
- **Too quiet between councils.** FL3 plus a relief rule could leave nothing between councils. *Check:* FL3's measure alone. The new problems are meant to fill that space, so this is also the test of the owner's point.
- **The rule just copies wise.** `careless_policy` against `policy` tests whether the setting matters.
- **FL3 turns away a family that has lived here a season.** The effect is the same, but it reads harsher. The card says so. The Hamlet newcomer rule, which answers on arrival, is the way out.
