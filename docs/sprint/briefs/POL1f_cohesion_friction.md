# Cohesion and friction from shared values (brief POL1f, 2026-12-03)
Status: proposed. Systems-designer (opus, medium), read-only against `sprint/2026-11-27/base`. No code changed.

**Direction (owner, 2026-12-03, BOARD Decisions "POL1d, player-first"):**
- A closed or selective town should feel tight-knit, proud and insulated.
- An open town should feel busy, skilled and quarrelsome.
- Neither stance is best everywhere.
- Game frame: "how culture and economics collide where families live while the player manages and works to grow a city into a nation."

## 1. The problem, from the player's seat

**Today, closing buys nothing.** In POL1dM, selective survivors' heed was 1.068 against open's 1.046 (noise). Value entropy was no lower (5.61 against 5.66), and nothing in the code reads how far a family shares the town's ways. `FamilyInitiative.get_receptiveness` (`family_initiative.gd:978`) reads these and nothing else:
- deference and self-rule;
- trust;
- communal or solitary work;
- respected voices;
- the Speaker's lead.

Help, sharing and quarrels (`social_decisions.gd`) read kinship, ties, character and norms, but never culture between families. So a player who turns away 92% of newcomers pays in hands and gets no culture back.

**What the player should feel:**
- **Selective town.** Appeals land and neighbours turn out for each other. Quarrels are rare, and when one comes it is between people who know each other. The cost is thin: one toolmaker, few hands, and slow growth through children.
- **Open town.** New trades and skilled hands arrive, and the town is busy. But the Families page shows strangers. Field quarrels flare, appeals reach fewer families, and help goes to "their own kind". Holding such a town together is the player's job: the Speaker, norms, recognition.

**What the player decides, and how often:**
- At every newcomer card (a few times a season at Hamlet; by-law from Village): "this family brings a trade we lack, *and* its ways clash with ours. Take it?" The right answer depends on what the town lacks, how cohesive it already is, and whether the player has the levers (Speaker, promoted norms) to absorb friction.
- Every few seasons, the player decides which norms to promote and whom to recognize or appoint. In a mixed town those levers matter more, which is the led/unled gap the owner wants.

## 2. The mechanic

Everything is behind the city meta **`pol1f_cohesion`** (a comparison switch: not saved, default off). With it off, every decision is byte-identical. No new system: four existing scored decisions and one existing receptiveness factor gain one term each. Each term has a reason in plain words and uses the existing seeded noise (`FamilyInitiative.get_noise`; no new noise draw, so noise sequences are unchanged).

### 2a. The measure: fit, and belonging

These come from one pure helper that POL1e's newcomer card also uses (one definition of "shared" and "clashing"):
- **Held values:** a family's catalog values (`CultureValues.CATEGORY_VALUES`) at strength > 0 (`HouseholdCharacter.get_strength`). The values that moved to personality (`MIGRATED_VALUES`) are excluded, and so are conduct values. A founding family holds about 17 values, a newcomer about 12 (`inherit_profile` with no parents picks one per category).
- **Widely held:** held by at least a third of the *other* households, and by at least 2 of them.
- **Shared:** the family's held values that are widely held.
- **Clashing:** a held value that is *not* widely held, while its exclusive opposite (`CultureValues.values_conflict`) *is*. Example: Devout where much of the town is Worldly.
- **Fit** = shared / held, from 0 to 1.
- **Belonging** b = clamp((fit - FIT_PIVOT) / FIT_SPAN, -1, 1) - min(0.3, 0.1 x clashing), clamped to [-1, 1].
  - Provisional constants: FIT_PIVOT 0.30, FIT_SPAN 0.20. A fit of 0.5 or more reads fully "of the town's ways", and 0.1 or less reads "a stranger here". Slice 0 sets the pivot from measured fits before any behaviour changes.
- **Small towns:** below 5 other households, b = 0 (no term). A founding camp has no "town's ways" yet.
- **Bands for the player:** b >= 0.33 "of the town's ways"; b <= -0.33 "a stranger here"; between, "between ways".

### 2b. The terms

| Decision (file) | New term, meta on | Size, for scale |
|---|---|---|
| Heed: `get_receptiveness` (`family_initiative.gd`) | +0.20 x b. Note: ", and it shares the town's ways" / ", though its ways are strange to the town" | Deference is 0.25 a level, voices ±0.3, the Speaker's lead ±0.2; mean heed ≈ 1.05 |
| Help with building: `get_help_desire` (`social_decisions.gd`), neighbour's project | +0.5 x (b_helper + b_owner) / 2, plus -0.25 per clashing pair between the two (max -0.5) | Threshold 1.5, noise ±0.75; sociability is 0.5 a level, kin 2.0+ |
| Help with communal projects (target null) | +0.25 x b_helper ("it feels the town is its own" / "it does not feel the town is its own") | Same scale |
| Sharing in a shortage: `get_share_desire` | Half the help term: +0.25 x mean b, -0.15 per clashing pair (max -0.3) | "they may have to leave" is +2.0 and still dominates |
| Pressing a field claim: `get_raise_desire` | -0.5 x mean b (strangers press harder: "they are strangers here"), +0.25 per clashing pair (max +0.5, "their ways clash: Devout against Worldly") | Assertiveness 0.75 a level, kin -2.0 |
| Making amends: `get_amends_desire` | +0.5 x mean b (negative for strangers) | The Speaker's mediation is 0.4-0.8 |

- **The town's character sets how hard it is on strangers,** through values families already hold (no new values):
  - Only the *negative* part of a pair term (toward a stranger, or a clash) is scaled.
  - x(1 + 0.25 x (clannish + insular + proud strengths)), capped x1.75.
  - x0.5 if the actor holds welcoming, cosmopolitan or adaptable.
  - So a proud, clannish town is hard on strangers, and a welcoming town barely notices them. Which values grow depends on whom the player admitted.
- **Nothing touches food, output, work or growth** (economic fragility principle: no modifiers). Strangers "bring skills and hands" through what already exists:
  - their calling's trade at ESTABLISHED proficiency (`HouseholdEconomy.ensure_seeded`);
  - their labour;
  - their family trade.
  - Cohesion pays only through who helps whom, who quarrels and who heeds.
- **Why pair terms are built on town fit:** "they are strangers here" is what families say, and the player can read it from one number per family on the Families page. The pair clash adds the felt texture (Devout against Worldly) at the cost of one 34-group check.

### 2c. Does fit drift? Yes, through existing paths only; no new drift in this milestone

1. **Fit is relative to the town as it stands.** If an open town fills with families from the same region, the region's values become widely held. The newcomers stop being strangers, and the *founders* become them. That is the "culture controlled less" half of the owner's intent, emergent, with no rule for it. Newcomers draw from `get_regional_value_counts`, so they resemble each other more than they resemble the founders.
2. **Children:** `inherit_profile` keeps 80% of the parents' values and fills empty categories from the settlement's counts. A stranger's grandchildren belong, so integration takes a generation.
3. **Experience:** `HouseholdMemory.add_evidence` already moves value strengths from lived events, which changes held values.

Assimilation in a family's own lifetime (drift toward neighbours) is not added; see owner question 1.

## 3. Information: what the player sees

- **Families page** (`scripts/ui/town_sidebar/families_page.gd`, detail lines near "Holds to"):
  - "Ways: shares 9 of its 16 values with much of the town; of the town's ways."
  - Or: "a stranger here; holds Devout where most are Worldly."
  - The band also appears as a short tag on the card list, so the player can scan for strangers.
- **Community and sidebar** (`TownSocial.get_sidebar_lines`): one line, "Ways: 11 families of the town's ways, 2 between, 4 strangers." This is the warning lead time: the stranger count rises before the quarrels do.
- **Decision lines:** the reasons above appear in the existing notes, unchanged in format:
  - "Helping the Ashby home (they share the town's ways; ...)";
  - "Demands that the Varn family stop trampling its field (they are strangers here; their ways clash: Devout against Worldly)";
  - "Keeps to its own work rather than help ... (their ways are strange to it)";
  - the heed note on appeals.
- **Newcomer card** (POL1e owns "brings / shared / clashing"): under the meta, POL1f adds one line in the Families page's words, "Would arrive a stranger here: as strangers, families heed the gathering less and quarrel more." The card then shows the consequence (no calling trap).

## 4. Risks

- **Runaway monoculture.** The loop is: strangers are helped and fed less in shortages → they leave more → the town grows more alike → the remaining strangers are stranger still.
  - Bounds:
    - (a) the terms are small against need and kin (+2.0 "may have to leave"; kin 2.0+), and sharing carries half weight;
    - (b) fit is relative, so a growing minority's values cross the one-third line and stop counting as strange;
    - (c) no term touches food or work.
  - Guard, measured: in selective-on against selective-off, value entropy falls no more than 0.3 bits, and the departure rate of strangers (b <= -0.33) rises no more than 1.5x.
- **Open towns made strictly worse.** Friction costs open towns, and cohesion pays selective ones. Unchecked, closing would simply win.
  - Countermeasures:
    - (a) the regional-enclave effect in 2c;
    - (b) welcoming and adaptable families halve friction, and an open town admits them;
    - (c) target 5 below caps open's loss at 10%.
  - If open loses more, halve the dispute and share terms first. Keep heed, which is the closed payoff.
- **TownRegard and the Speaker.**
  - Heed now stacks five pulls: deference, trust, voices, the Speaker's lead and cohesion. Cohesion is capped at ±0.2, below voices (±0.3).
  - High-fit families are often kin, so kin weight (`KIN_WEIGHT`), voices and cohesion compound in lineage towns. Watch heed's 90th percentile: it should stay at or below 1.8.
  - Mediation (`TownRegard.add_mediation`, 0.4-0.8) now has more stranger quarrels to settle. That is intended: the Speaker becomes the open town's tool.
  - Watch that the Speaker in open towns is not always a founder because influence follows kin. Report the Speaker's band.
  - `judge_distribution` is not changed. Resentment of favouritism toward strangers is a possible later step, not this one.
- **Save fields: none.**
  - Fit and belonging are computed from saved state (values, strengths, households).
  - Any cache lives in an underscore field on `TownSocial` (`SaveCodec.capture` skips "_" names).
  - Nothing goes into `tests/support/sprint_added_fields.gd`, and the pinned-md5 reference tests stay as they are.
  - Measurement-only tallies, if added (for example how many decisions a ways term tipped), are also underscore fields.
- **Determinism.**
  - The terms are pure functions of state, with no RNG, and `get_noise` keys are unchanged.
  - The cache must give what a fresh computation would at every read, so a game loaded mid-day decides as the original would have. Key it on (day, household count, next household id, `social.value_changes`), which covers arrivals, departures, births and strength changes, or compute fresh.
  - Iteration over households stays in id order.
  - With the meta off: reference tests and the map fingerprint are unchanged, and POL1dM's year-6 numbers reproduce exactly.

## 5. Measurement (fixed before running)

**Design:**
- POL1dM's: 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year --attention-log`.
- Players: none, policy_open, policy_selective, and POL1dM2's skills_first and mixed. If POL1dM2 has not defined these:
  - skills_first welcomes any newcomer that brings a trade with 0-1 holders; otherwise it welcomes when food holds 30 days.
  - mixed welcomes one that brings a needed trade and has at most 1 clashing value, or passes selective's test.
- Arms: meta on for all five. Meta off reuses POL1dM for none, open and selective (after a check that year-6 numbers reproduce), and adds skills_first and mixed if POL1dM2 has not run them.
- Size: 75 towns on, plus up to 30 off. About 1.5x POL1dM's wall-clock; logs on the C: SSD (`fast_logs.ps1`).

**New TOWN-line fields, under the meta only:**
- fit mean and median, and households by band;
- `disputes_raised`, `disputes_settled`, `help_weeks`, `shares` and `share_requests` (existing `TownSocial` counters);
- departures by band;
- the Speaker's band;
- newcomers by "brings" and by clash (from the POL1e reading at the card).

**Targets:**

| # | Target | Read as |
|---|---|---|
| 1 | No stance dominates | Each of open and selective has the most people at year 12 on at least one site kind (3 starts summed; ties count for both); skills_first and mixed reported. No stance beats every other on all of people, towns ok, hardship deaths per 100 person-years and heed in 10 or more of the 15 paired towns (the director's "10 of 12", rescaled to 15 pairs) |
| 2 | Selective's heed above open's | Survivors' mean heed at year 12: selective - open >= 0.10, and selective higher in at least two-thirds of the towns where both survive |
| 3 | Open quarrels more | Disputes raised per 100 household-years: open > selective (sign test over pairs); help weeks per household-year: selective > open |
| 4 | The led/unled gap holds | (mean of the led stances - none) in people at year 12, meta on, is no smaller than with the meta off, less 5 people a town |
| 5 | Open is not gutted | open-on people >= 90% of open-off at year 6 and at year 12 (paired means) |
| Guard | Monoculture and hardship | Selective-on entropy >= selective-off - 0.3 bits; strangers' departure rate on/off <= 1.5x; hardship deaths per 100 person-years, on against off, up no more than 10% for any stance |

**Reported, no target:**
- **Collision rate:** the share of newcomers at the card who bring a needed trade (0-1 holders) *and* clash (b <= -0.33, or 2+ clashing values), by stance and by year. Below 10%, the core dilemma is too rare to carry the stance choice; say so. Above 50%, it is the only kind of newcomer, which is no choice either.
- The fit distribution: natives against newcomers, and at year 1, 6 and 12.
- How often a ways term tipped a decision.
- Warning lead time: months from the stranger count first reaching 25% of households to the first year in which disputes double.

Noise: 15 towns a player and one run each. Use sign tests on pairs, and say which results are inconclusive.

## 6. Implementation slices (sonnet engineer unless marked)

| Slice | What | Files | Review |
|---|---|---|---|
| S0 Fit reading (read-only) | Pure `CultureValues.get_fit(held, counts, others)` → {shared, clashing, fit}; `TownSocial.get_ways(household)` → adds belonging and band (cached, underscore); TOWN fields under the meta. Unit test: exclusive groups, strength 0, migrated values, the small-town rule. Coordinate with POL1e: its card calls the same `get_fit` | `culture_values.gd`, `town_social.gd`, `tests/sim/divergence_check.gd`, a new `tests/pol1f_fit_validation.gd` | sonnet; director checks |
| S0 check | One short batch: open against selective, 5 sites x 1 start, 6 years, meta on with S0 only (no behaviour change). Read the fit distributions and set FIT_PIVOT and FIT_SPAN | harness only | sim-scientist |
| S1 Terms | The heed term in `get_receptiveness`; the help, share, raise and amends terms; the culture scaling; constants in a POL1f block at the top of `SocialDecisions`. Meta-off byte-identity test; a constructed-town test with one stranger and one native that checks each term's sign and reason; a save/load-mid-run determinism check | `family_initiative.gd`, `social_decisions.gd`, `town_social.gd` | **opus review (cross-system: every appeal, help and quarrel)** |
| S2 What the player sees | Families page line and tag; the sidebar ways line; the newcomer card line (after POL1e merges) | `families_page.gd`, `town_social.gd` (`get_sidebar_lines`), `town_petitions.gd` (`describe`, NEWCOMER) | sonnet; windowed screenshot check |
| S3 Measure | Stand-ins if POL1dM2 hasn't landed; collision counting; the batch in section 5 | `tests/sim/divergence_check.gd`; results in `docs/sprint/results/POL1fM_measure.md` | sim-scientist (sonnet) |

S1 and S2 both touch `town_social.gd`, in different sections, and `main.gd` is not touched. Order: S0 and its check, then S1, then S2 and S3 in parallel.

## 7. Grounding

- Putnam (2007, "E Pluribus Unum", *Scandinavian Political Studies* 30:2) finds that in more diverse communities, trust and civic engagement fall in the short run, within groups as well as between them, and that new shared identities form over a generation or more. That supports the friction terms and their fading through children.
- The skills side: the Edict of Potsdam (1685) brought about 20,000 Huguenot artisans into Brandenburg-Prussia, a deliberate "skills-first" welcome. Frontier ethnic enclaves (German and Scandinavian townships in the 19th-century US Midwest) show chain migration making newcomers the majority culture. That supports the regional-enclave effect in 2c.
- The rates are game convention, sized against the terms beside them.

## Owner questions (direction only)

1. **Can strangers come to belong in their own lifetime, or only through their children?**
   - Options:
     - (a) children only, the existing inheritance: closing or opening is a generational choice, and a mistake is undone at the cost of a generation;
     - (b) add slow drift toward the values neighbours widely hold, so an open town can knit itself together within about a decade, perhaps faster under the Speaker or promoted norms.
   - Recommendation: (a) for this milestone. If target 5 fails, (b) is the first lever, because it softens open towns without weakening closed ones.

Everything else (the thresholds, term sizes, whether friction reaches sharing at half weight, the culture scaling) is the director's call, set from S0's check and the measure.
