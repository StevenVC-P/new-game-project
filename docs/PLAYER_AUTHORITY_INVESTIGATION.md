# Player Authority and Family Autonomy: Investigation

Owner brief, 2026-11-08 ("Reassessing Player Agency and Family Autonomy"). This is a design investigation and recommendation, not an implementation. Nothing in the game changed. Branch `docs/player-authority-investigation`.

Evidence used:
- `docs/archive/PLAYER_AGENCY_AUDIT.md`, rounds 1–6;
- Player Agency A and B (`docs/player_agency/` on `feature/player-agency`);
- `docs/COMMUNITY_PRIORITIES.md`, `docs/GUIDING_WISDOM.md`, `docs/EMERGENT_RECOGNITION_AND_LEADERSHIP.md`;
- the decision code itself: `FamilyInitiative.get_work_desire` and `get_receptiveness`, `OccupationReview`, `CommunityPriority`, `FocusedAppeal`, `GuidingWisdom`, `TownCompact`, `TownCommons`, `HouseholdMigration`.

## 1. Diagnosis

### The short version

The families aren't too autonomous. **They are also the town's planner.** Every family, choosing its work, reads the whole town's state and weighs the town's need:
- how much food the town grows against what it eats (`get_food_ratio`);
- whether the town will run out of a good within the season (`get_shortage`, weight 4.0);
- how many other families already make it ("others already make tools", −2.5 per producer);
- the town's wood margin through next winter.

So each family already does what a good leader would: it looks at the whole settlement, sees what's missing, and fills the gap. The town's labour is allocated close to well by default. A player's priority then adds one more term of +2.0 × receptiveness (0.2–1.75) to an allocation that is already reasonable. **When the player pushes, they mostly push a sound allocation out of balance.** That's why:
- unattended towns match or beat managed ones;
- every lever that tips many decisions (investment from founding: 106–140 tipped per town) loses people;
- the lever that pays most is one well-timed appeal at founding, before families' town-reading has anything to read.

This changes what "4–5 on the scale" should mean. **Raising the weight of the player's priority, with families still reading the whole town, would make the player's hand stronger and the town worse.** Round 3's priority switcher and Step 2's "priorities first" (0 of 12 towns survive) already show what a strong pull on a good allocation does.

The fix is to move **town-level reasoning out of the household and into the community**, where the player stands. Families keep full authority over their own household: their work, their home, their larder, their values. What they learn about the town's needs reaches them through the community: the gathering, its customs and its asks, which the player leads. Then the player's direction carries real information and coordination that families don't have on their own. That's leadership, not command, and it matches the North Star in `AGENTS.md`: the player controls what the community holds in common; families decide what is their own.

### The six causes, separated

| Audit finding | Main cause | Secondary |
|---|---|---|
| Unattended towns outperform managed ones | **1.** Families already plan the town (above) | 6 |
| Most minutes bring no new decision (85–90% after founding) | **6.** Few coordination problems are left for a leader, because families solve them | 2: levers don't grow with the town |
| Common cards give nothing to do ("Workplaces stand empty" 77% of days, "Timber is running out" 52%) | **3.** Poorly communicated authority | 5 |
| Steward-led towns did worse | **4.** Economically ineffective actions, plus a stand-in fault | — |
| The 25-household ceiling was invisible | **3.** The authority existed (only the player marks home land) and nothing said so | — |
| Public investments consumed labour without returns | **4.** Ineffective actions | 5: the player can't see what an act did |
| The Speaker was ignored | **4/5.** Any Speaker leaves trust below having none, so ignoring it is rational; and no stand-in ever modelled it | — |

**Where this differs from the brief's reading:**
- **"Steward-led towns did worse" is weaker evidence than it reads.** B traced it to one stand-in fault: commissioning a tool mender in the founding weeks, which took wood and a family off food. B2 corrected that, and the steward matched the attentive player (11 towns ok, 35 against 34). What remains is the road out: it brings raids (about 48,000 units taken across 15 towns) and trade too small to matter (a lot is worth about 15 grain). That's cause 4, not family autonomy.
- **"The Speaker was ignored"** is partly an artefact: no stand-in player appoints one. The measured result is the real problem: favouritism and opposition the town didn't have before.
- **The one lever with a large, real upside is home land.** Towns held at the ceiling grew from 25 households to 35–58, +66% people at ten years. Hunger didn't rise, and towns below the ceiling were unchanged. Its lesson for the redesign: **player authority pays when it lifts a constraint families can't lift themselves.** Nudging choices families already make well doesn't pay.

## 2. Family decision inventory

Influence ratings come from the matched audits where measured, and from the code where not.

| Decision | What drives it now | Player's existing influence | How much it matters | More player authority? | Stays with families |
|---|---|---|---|---|---|
| **Work and profession** (first choice; `get_work_desire`) | Calling (+3), the town's food, wood and tool state (up to +4 each), shortage within the season (×4), land in reach (×3), known work (up to +2), hunger and cold (×4), noise 0.75 | Priority (+2 × receptiveness), focused appeal (+2, 90 days), the wisdom Prepare | Large at founding, otherwise small; **harmful when broad** | Yes, through the community's view of the town and quantified asks (section 3) | Which family answers, and whether |
| **Reconsidering work** (`OccupationReview`) | Yearly review, or a trigger: hunger, shortage, travel, timber failing, tools short; a change needs a margin of 2.0 | A priority weighs in but never starts a review | Small | Yes: an open community ask should be able to prompt a review (rate-limited) | The margin, the cost of changing, tenure |
| **Production quantity** | Fixed by building, tier, proficiency, tools, land; hours via long days | Housing priority (long days on homes) | Small | Indirectly: institutions (obligations) and quality | Effort and hours |
| **Construction of their own buildings** (improving hand work into proper workplaces, homes) | Improve desire (threshold 2.0), spending risk on the stores, season, wisdoms Pride and Prepare | Priority (investment), stores rule, wisdoms, residential land | Medium; **stores rule "priorities first" is decisive** | Through what the community funds, not what families build | What and when they build for themselves |
| **Public construction** | The player plans; families help by the norm appeal (1.5) and the cooperation priority | Shared works, commissions, cooperation | Real, but **returns too small** (fences, storehouses: nothing measurable in six years) | Yes: labour for communal work paid from the commons (relief work) | Whether to give time |
| **Housing** (where, when) | Home sites on residential land near work | **Residential land: only the player marks it** | **Decisive past 25 households** (+66%) | Already strong; needs visibility (done in B) and policy on plot size | Choice of site |
| **Resource acquisition and storage** (larders, secondary work, market) | `HouseholdEconomy` larders, `TownMarket` exchange by need and scarcity | Compact rates, grant rule, reserve days | Compact is decisive for distribution; **private compact: 33% of hunger happens beside spare food** | Yes: exchange institutions (work for food, the commons as buyer) | What a family keeps |
| **Trade beyond the town** | Traders arrive when the town is linked by road | The player arranges lots with the community's surplus | **Negligible** at today's lot size; the road brings raids | Not until trade economics change | — |
| **Sharing and help** (`TownSocial`, `SocialDecisions`) | Values, ties, trust, the norms | Wisdoms (Endure, Prepare), cooperation, honours | Small, slow | Through customs that become expected (section 3, B) | Whether to give |
| **Household formation** | Marriage between lineages; a new family forms only into an empty house | Home land (the house supply) | Decisive through houses only | Yes: inheritance and plot customs (section 4) | Marriage and children |
| **Migration** (arrive, leave) | Attraction from food stored, shortages, soft needs; hardship points against a value-adjusted threshold | Indirect (whatever improves the town) | Indirect | No new lever; it should follow from how the town is led | Whether to stay |
| **Community participation** (Speaker, disputes, voices) | Regard, ties, trust | Speaker appointment, honours | **Negative on average** (trust falls) | Revisit the Speaker's role (section 3) | Opinions, opposition |
| **Cultural transmission** (`CultureValues`, `HouseholdMemory`) | Inheritance, experiences turned into lessons, at most a level a year | Wisdoms frame lessons (+0.5 support) | **Small, and it doesn't grow** (`GUIDING_WISDOM.md`) | Modestly, and slowly (decision 5) | All of it, finally |

## 3. Recommended authority model

### The three layers, mapped onto how families decide

Every family decision stays a sum of explained terms with seeded noise, as now. What changes is where the town-level terms come from.

| Term | Today | Proposed |
|---|---|---|
| **Household terms:** calling, skill, own hunger and cold, own larder, land in reach, kin, its own buildings | The family computes them | Unchanged |
| **Culture:** the family's values and temperament | Inherited and learned | Unchanged. The player cultivates slowly (A below) |
| **Town need:** food ratio, shortage, producer counts, wood margin | Each family reads the town directly | **Comes from the community's view**: the asks standing in the town. Unattended, the gathering raises them itself (below) |
| **Institutions:** compact, reserve, grants, land designations | Change what families may take, keep or build | Unchanged in kind, extended (B below); voluntary customs separated from binding rules |
| **Active management:** priority, appeals | One whole-town focus (+2 × receptiveness), or a 90-day appeal | **Quantified asks that fade when filled** (C below) |

#### A. Culture: cultivated and inherited

Keep it at the strength of a nudge, as `GAME_VISION.md` says ("mostly emergent, with player nudges"). The player's lever is what the community rewards and repeats: the wisdoms, honours, and which families prosper under its institutions. What should change is that a held wisdom's effect **grows** as families live by it and pass it on. Today it stays at +0.5 support for ever. Changing the leader's wisdom should not erase a culture: families raised under the old one keep it.

#### B. Standing rules and institutions

Several already exist and are institutions in all but name:
- the compact's rates;
- the grant rule;
- the protected reserve;
- the stores rule;
- residential land and kept woods.

Two changes:
1. **Separate customs from binding rules.**
   - **A custom** works through expectation: the norm appeal, conformity, and neighbours' regard.
   - **A binding rule** changes what a family may do or keep. The compact and the reserve are already binding; kept woods too.
   - Binding rules should carry their enforcement cost in families' terms: trust, resentment, and departures from families whose values oppose the rule. That is the vision's "culture pushes back" (`GAME_VISION.md`, Government).
2. **Add the institutions that solve coordination problems families can't** (section 4): work for food from the commons, communal obligations, and later inheritance customs.

#### C. Active management: quantified asks

Replace "one priority for the whole town" with **asks the community posts with a size**:
- "two more households on food";
- "60 days of labour on the storehouse before first frost";
- "someone to take up toolmaking".

Families answer by their own terms plus the ask's weight. **Each answer shrinks the ask, so it stops pulling on everyone else.** That fixes the audit's main harm: a whole-town priority pulls free families away from the town's other needs. `FocusedAppeal` is already half of this; Round 1's proposal 4 was the same idea.

With asks that fade, the ask's weight can safely be stronger than today's priority: comparable to a calling (3.0) rather than +2.0. That is the "4–5". Families still decline when their values, skills, land or commitments weigh more, and they say why.

### Who raises asks when the player doesn't?

This is the decision that sets how good an unattended town is (decision 1). I recommend **the gathering raises them itself, imperfectly**:
- **The town's respected voices name needs.** They do it with a lag (a season's review), and through their own interests (a farming voice over-weights food).
- **The Speaker becomes that voice once there is one.** It finally gets a role worth appointing for, and one worth replacing.
- **The player's edge is real and honest:** timeliness, foresight (the forecast), impartiality and scale. Its asks replace or add to the gathering's.

Unattended towns still coordinate, through the gathering, the market's prices and kin. They do it less well, and that is a realistic limitation, not an artificial incompetence. How much worse they get must be measured (experiment E1), never set.

### Why not "families evaluate community priorities first, then choose how"?

A strict two-stage decision (the town decides, families pick how to comply) is command with extra steps. It removes the variation, adaptation and resistance the brief wants. **A posted ask that families bid on keeps them deciding whether and who.** It also keeps the existing machinery: terms, reasons, receptiveness, noise and the recorded views.

### Scale

The same structure is what Phase 4 needs:
- **A settlement's context is computed once per review:** its asks, institutions and the gathering's view, per town, and later per district.
- **Each household or weighted group takes a profile and that context** (`GAME_VISION.md` scale guardrail: "decisions take a profile and a context").
- **A group of a thousand households answers an ask with a share**, from the spread of its members' terms, instead of a thousand individual choices.
- **The player's direction stays a few dozen numbers per settlement,** however large it grows.

It's likely cheaper than today. Each family currently scans the town's buildings for producer counts and shortages, per candidate trade, every week. Not measured.

## 4. Lever inventory

### Existing levers

| Lever | Layer | Measured effect | Observable? | Verdict |
|---|---|---|---|---|
| Guiding wisdom (2, then 3, choose once) | Culture | Small; doesn't grow over time | Views shown; lessons shown | Keep; let it compound |
| Honours, reward helping | Culture | Not measured in these audits | Partly | Measure before changing |
| Compact (communal / shared / private, per category) | Institution, binding | Decisive. Private: a third of hunger beside spare food | Yes | Keep; add exchange (below) |
| Grant rule (none / in need / equal) | Institution, binding | Real (Phase 0) | Yes | Keep |
| Protected reserve (days) | Institution, binding | Reserve last: shared hunger deaths 67 → 23 | Yes | Keep (Phase 0, locked) |
| Stores rule (open / priorities first) | Institution, binding | **Catastrophic with housing or cooperation** (0/12 towns) | Warnings shown | Keep; it's a true hard rule, and its cost is real |
| Residential land | Institution (land use) | **+66% people where the ceiling binds** | Now, with B's card | Keep; it's the model lever |
| Kept woods | Institution (land use), binding | Situational: +6.6 on difficult land; −11 to −22 when overused | The card states both sides | Keep |
| Work ground, home plots | Institution (land use) | Not separately measured | Yes | Keep |
| Community priority (one of four) | Management | Food −18.6 on ordinary land; investment +9.5 on difficult; a switcher gambles | Views and tipped decisions shown | **Replace with quantified asks** |
| Focused appeals (90 days) | Management | Largest positive lever, mostly one appeal at founding (Round 6: +1.5 to +2.5) | Responses shown | Fold into quantified asks |
| Shared works (road, storehouse, watch post) | Management | Storehouses: nothing measurable in six years; road: raids | Cost shown | Fix the returns (section 5) before adding authority |
| Commissions (any building) | Management | Early tool commission ruinous; later, neutral | Cost shown | Keep; it should never be suggested at founding |
| Clear woods, till land | Management | About neutral; tilling seldom needed | Now carded | Keep |
| Player-arranged trade | Management | Negligible (lots of about 15 grain) | Yes | Needs trade economics, not authority |
| Militia | Management (crisis) | Not measured here | Yes | Measure |
| Speaker appointment | Institution (office) | **Trust below having none** | Yes | Give it a role (the gathering's voice) or leave it |
| Families lead / classic rules | Something else (a mode) | — | — | Not a lever |
| Cards, views, predictions | Information | The gap behind the ceiling and the land cases | — | The cheapest wins are here |

### Missing levers, by the coordination problem each solves

None of these places a building or assigns a family.

| Missing lever | Layer | Coordination problem it solves | Evidence it's needed |
|---|---|---|---|
| **Quantified asks** (households to a trade, labour-days to a project, by a date) | Management | Saying how much, so answers stop pulling once filled | Every broad pull in the audit |
| **Relief work:** commons food for days of communal labour | Institution | Exchange for families with nothing to sell; labour for public works | Private compact: a third of hunger beside spare food (B) |
| **The commons as buyer:** the community feeds a specialist for its output | Institution | Lets a toolmaker or mason specialize without starving | Founding tool gap; the early tool-commission harm |
| **Seasonal targets** ("by first frost: 120 days of food, 60 of wood") | Management | Timing: preparing before the hazard, not after | Founding famines; cards that come a week ahead |
| **Communal obligations** (a share of days or output to the commons), voluntary or binding | Institution | Public goods under an independent culture; the brief's example of resistance | The brief, section 3 |
| **Inheritance customs** (divided or kept whole) | Institution | Household formation, larger families, land concentration | Phase 3 already plans inheritance and estate division |
| **A food and wood forecast** | Information | Seeing the season ahead | `TOWN_UI.md` lists it as missing data |
| **Attribution** ("this ask moved 3 families; the storehouse saved 40 days of hauling") | Feedback | Learning which acts paid | Cause 5 |

## 5. The most important changes, in order

1. **Move town-level reasoning from households to the community** (the gathering's view and the asks). This is the structural change, and the only one that makes player direction informative rather than redundant. It must be proven first (E1).
2. **Replace the single priority with quantified asks that fade**, at a weight that can match a calling (E2, E3).
3. **Give the commons coordinating institutions:** relief work and the commons as buyer. They solve real problems families can't solve alone, using existing systems (`TownCommons`, `TownLedger`, construction, families' choices). E4.
4. **Fix the returns of public investment before giving it more authority.** Trade lots too small to support specialization, a road that mostly brings bandits, storehouses whose hauling saving doesn't show in six years. These are economic questions. More authority over a weak investment only spends more labour on it. Measure each investment's labour cost against its benefit, and fix whichever isn't credible.
5. **Information and feedback**, which are cheap and change nothing in the simulation: buttons on the two most frequent cards, the forecast, and attribution of what each act did.

### Gameplay cadence

| Kind | How often | Examples |
|---|---|---|
| Long-term culture | A few times a generation | Wisdoms, what is honoured, how the leader answers resistance |
| Standing institutions | When the town crosses a stage, or a rule is challenged | Compact, reserve, obligations, inheritance, land use, the Speaker |
| Recurring management | About once a season | Seasonal targets, asks, public works, home land as room runs short |
| Situations and crises | When they arise | Famine, raids, a failing livelihood, a dispute over land, a family resisting a rule |

**What to expect honestly:** a hamlet won't offer a decision every minute, and shouldn't. The fix for the quiet middle (A: 85–90% of minutes) is decisions that **come with growth**. The season's targets give a decision about every three minutes at one game month per real minute. Institutions unlock with stage, and resistance to rules produces situations. Today, minutes 60–120 offer no more than minutes 30–60. That's the curve to change.

## 6. Implementation implications

### What can be reused

- **The decision machinery:** scored terms with reasons, seeded noise (`get_noise`), receptiveness by kind of request, recorded views and backing, tipped-decision counts.
- **`FocusedAppeal`,** the prototype of a fading ask.
- **The compact, commons, reserve, residential land, kept woods,** which already are institutions.
- **`TownSocial`'s respected voices and the Speaker,** the natural voice for the gathering's own asks.
- **The harnesses:** the attention observer and report, `intervention_check`, `divergence_check`.
- **Every Phase 0–2 economic mechanism:** land, stocks, the farming year, soil, livestock, the ledger, the market.

### What needs substantial revision

- **`FamilyInitiative.get_work_desire`:** its town-level terms (food ratio, shortage, producer counts, wood plenty) move to the community context.
- **`OccupationReview`:** its town-shortage triggers, likewise.
- **`CommunityPriority`:** from one focus to asks. Its views and backing carry over.
- **`GuidingWisdom`:** a held wisdom's influence grows with practice.
- **The Speaker's role.**

### What may become obsolete

- The single whole-town priority as a decision term. It could remain a "theme" that posts a default set of asks.
- Repeated appeals as a standing pull. The owner already judged that too close to a hidden command.
- Some cards, once asks replace them.

### Which Phase 1–2 results stay valid

- **The world and the economy:** land from position, the land-use record, the stocks, the farming year, soil, livestock, the benchmark, and E13 V0's hunger logs. These describe the world, not how families choose, so they stand.
- **Matched-sim outcome numbers** (people and towns ok at year six) are measured against today's decision rules. If change 1 lands, the baselines must be rerun, and the conclusions drawn from them rechecked. The judged rates held for review in S10–S14 concern the land's year and mostly stand.
- **Phase 3** (culture, lineage, inheritance) is where this naturally lands: inheritance and estate division is an institution, and lifetime value change is the culture layer. I recommend deciding this model **before** Phase 3's decisions, because they assume how families decide.
- **Phase 4** (grouped families) gets easier: a context object per settlement, answered by groups as shares.

### Risks

- **Determinism:**
  - every new term must draw noise from keyed seeds, as now;
  - the context must be built in a fixed order;
  - new decision keys change noise streams, so every baseline must be rerun on the same commit as its comparison.
- **Saves:**
  - asks, institutions and the gathering's view are new domain state and need `GameState` lines;
  - an old save would load, but would play under the new rules, so it would no longer decide as it did. Acceptable while incubating, but it's your call.
- **Performance:** likely a gain (above), but each family's terms currently read the latest town state, and a lagged context reacts more slowly. That is intended, and it must be measured, since a lag in a founding famine is fatal.
- **Unattended towns will get worse** if families lose the direct view of the town. That is the point and also the risk. If the gathering's own asks are too weak, "no player" becomes a death sentence, which the vision doesn't want ("failure real but recoverable"; collapse rare).
- **Scope:** this touches `family_initiative.gd` and `occupation_review.gd`, the core of how families decide. It's a new major system, so under the Phase 1–3 authorization it needs your word.

## 7. Proposed experiments

All matched: same lands and starts, same commit, every change behind a switch, weights fixed before the run, results reported in full, including failures. Players: none, attentive, steward (corrected), plus a deliberately harmful player.

| | Question | Change (behind a switch) | Measures | Size |
|---|---|---|---|---|
| **E0** | Does better information alone raise what good play earns? | Interface only: buttons on the two notification cards, a food and wood forecast | Attention report (decisions per minute), steward against none | Small |
| **E1** | If families stop reading the whole town, does the player's lever value rise, and how far does the unattended town fall? | Town-level terms come from (a) the gathering's lagged, biased view, (b) nothing (a lower bound), (c) today's rules | People, towns ok, hunger, capacity, Gini, values; gap between attentive and none | Medium: the key experiment |
| **E2** | Do quantified, fading asks avoid the broad priority's harm? | Under E1(a): asks in place of the priority, at today's weight (2.0) | Towns worse/better than none; the harmful player's damage | Medium |
| **E3** | What is the shape of the authority dial? | E2 at ask weights 2, 3, 4 and 6, declared in advance as a curve, not a search for the best | Gain of good play and harm of bad play, by weight | Runs only |
| **E4** | Do coordinating institutions fix the private compact's exchange failure? | Relief work; the commons as buyer of a specialist's output | Share of hunger beside spare food (33% now), towns ok under private | Medium |

**Order:** E0 at once (it's interface only). Then E1, which decides whether the rest is worth doing. E2 and E3 on E1(a). E4 can run alongside, on today's rules.

**What would change my recommendation:** if E1(a) drops unattended towns sharply while attentive play doesn't rise much, the town-reading isn't the main cause. In that case the better path is change 3 (institutions) and change 4 (returns) on today's decision rules.

## 8. Decisions for the owner

1. **Do families keep their direct view of the whole town?**
   - (a) **Recommended:** it comes through the gathering, lagged and biased, and the player's asks replace or add to it.
   - (b) Removed entirely.
   - (c) Kept as now, with more authority given only through institutions and asks.

   How much worse an unattended town may become is the real question here, and E1 measures it.
2. **Replace the single community priority with quantified asks that fade?** Should the four priorities stay as themes that post asks?
3. **The authority dial:** run E3 as a curve and you choose the weight, or fix the ask weight now (for example, equal to a calling, 3.0)?
4. **Binding rules at hamlet scale:** which rules may bind before there is a government (today: the compact, reserve, stores rule, kept woods), and is the enforcement social only (trust, regard, departures) until Town?
5. **Culture's strength:** keep it at "nudges" as the vision says, and let held wisdoms compound over generations? Or give the player more cultural authority than the vision now allows? I recommend the first; the second would change `GAME_VISION.md`.
6. **The Speaker:** make it the voice of the gathering's own asks, or leave it as it is?
7. **Relief work and the commons as buyer:** authorize them as E4?
8. **Sequencing against the roadmap:**
   - (a) **Recommended:** E0–E4 on an isolated branch now, then decide the model before Phase 3's decisions. Phase 2's held branches wait for your review as they are.
   - (b) Finish Phases 2–3 first, and run this after.

   This is a new major system, so the Phase 1–3 authorization doesn't cover building it.
9. **Old saves:** accept that a save made before the change plays under the new rules?

## 9. What was built and what it showed (2026-11-08)

The owner then asked for the game to be completed on this direction ("I trust your judgement"). The recommended answers to section 8 were used: (1a) behind a switch, (2) sized asks that fade, (3) weights fixed in advance (urgent 4, need 3, comfort 1.5 under the gathering's view; 2.0 under the direct view, as before), (5) culture as nudges, with held wisdom compounding, (6) the Speaker voices the gathering's asks, (7) relief work, (8) on a branch, then `develop` for the playtest, (9) old saves removed.

**Built** (`feature/authority-asks`; `tests/community_asks_validation.gd`):

- **Community asks** (`FocusedAppeal`): an ask names a good and how many more families it wants, and ends when filled or after 90 days. The player can ask, ask for one more family, or withdraw. Under the gathering's view the gathering meets monthly and raises the town's asks; families stop reading the town's aggregates and see its danger through the gathering.
- **Town rules** (Esc): how families learn what the town needs, the gathering's asks or each family reading the town.
- **Interface (E0):** "Food ahead" and "Wood ahead" in the overview; ask buttons on the empty-workplace and timber cards; the asks section on the Community page; who raised each ask and who answered.
- **Relief work** (switch on the commons card): under a compact, the commons pays a family in need 1 food a day for spare time on a communal site.
- **Storehouses keep food:** spoilage 0.4 times as fast for up to 600 food per storehouse, the player's answer to S10.
- **Wisdom compounds:** +0.25 lesson support for each year held, up to 1.5.

Phase 2 (S10, S11 off, S12, S14) and Player Agency A and B were merged first: the investigation's results stand on them.

**Matched results** (5 lands × 3 starts, 6 years, ordinary; `tests/sim/summarize_authority.py`):

| Year 6 | Towns ok | Median people | Food made | Paired vs none (better/worse) |
|---|---|---|---|---|
| Direct view, no player | 6 of 15 | 0 | 226,721 | |
| Direct, attentive | 8 | 25 | 397,799 | +16.7 (5/3) |
| Direct, attentive + home land | 8 | 25 | 399,844 | +18.0 (5/3) |
| Direct, overasking | 7 | 19 | 431,658 | +20.4 (6/3) |
| Direct, leader (sized asks, home land) | 6 | 0 | 232,755 | +1.2 (1/1) |
| Direct, relief (leader + early storehouse) | 5 | 0 | 250,110 | -1.0 (2/5) |
| **Gathering view, no player** | **4** | 0 | 282,278 | |
| Gathering, attentive | 6 | 0 | 300,429 | +5.4 (2/3) |
| Gathering, overasking | 4 | 0 | 184,615 | -9.4 (1/3) |
| Private compact + commons, no player | 1 | 13 | 198,659 | |
| Private, attentive | 3 | 18 | 244,523 | +5.6 (6/0) |
| Private, relief | 2 | 14 | 221,891 | +2.1 (4/2) |

**What it means:**

- **The gathering's view lost, in the case named before the runs** (section 7): unattended towns fell from 6 to 4 ok, and attentive play gained a third as much. It is not the main cause of the redundant pull, so the game plays under the direct view (`TownInfluence.PLAYED_VIEW`) and the gathering's view stays a choice in Town rules. Under it, overasking does real harm (-9.4), which is the authority the brief asked for, but good play doesn't pay enough to make up for it.
- **Asks sized from the town's shortage add nothing under the direct view** (+1.2): families already read the same shortage. The attentive player's broad appeals still pay most.
- **Relief work barely runs:** 85 days across 15 private towns in six years, +2.1. It doesn't fix the private compact's exchange failure at this size. On the ordinary compact it never runs (no common store), and an early storehouse cost the town a little.
- **Phase 2 halved the unattended baseline.** Before it (Player Agency B, same settings) no player reached 9 towns ok, median 27, 433,000 food; now 6, median 0, 227,000. Most of it is S12's tiring soil and S10's spoilage (`docs/phase2/S10_S12_S14_review.md`). Good play pays about as before (+2 towns), so the game is harder rather than less responsive. This is the playtest's first question.

**Next, by this evidence:** change 3 and change 4 (institutions and returns) on today's decision rules, as section 7 said for this case; relief sized larger or open to any family; and the owner's call on Phase 2's rates after playing.
