# Why the closed town loses everywhere (brief POL1d, 2026-12-03)
Status: analysis, no change made. Systems-designer, from POLM2's logs (`ngg-s-runs2/test-logs/div/POL1b`, `att/POL1b`, commit fe5f190) and code. No Godot runs.

**Owner intent (2026-11-28):** "active rejection can lead to a powerful insulated culture that has slow growth, vs a very open policy leads to fast economic growth but a culture that's controlled less"; no single best setting.

## Short answer

1. **The "207 deaths" headline is mostly an accounting error.** `divergence_check.gd` (about line 408) counts every household gone without a departure as an old-age death. `TownPetitions.turn_away` (`town_petitions.gd:640`) removes the household without counting a departure. So the 171 turned-away households show up as "old age". The sum also adds households (old age) to people (hunger, cold).
2. **The closed town doesn't die of hardship. It dies of being small.** It stays at 2-8 households for five years, has one toolmaker and one woodcutter, never reaches Village, and one bad season empties it.
3. **The stand-in plays a total refusal at every size**, with no gate and no partial answer available below Village. No sensible insular player would do that.
4. **Six years is shorter than the closed town's growth mode.** A child takes up to 72 months to become an adult (two 36-month cohort steps, `household.gd`), so births can't show in the run.
5. **No existing system turns shared ways into heed.** So even surviving closed towns have no payoff to show.

## 1. Corrected outcomes (year 6, 15 towns each; summed from the TOWN lines)

| Player | Hunger + cold deaths (people) | Old age (households), turn-aways removed | Turned away | Departed | Arrived |
|---|---|---|---|---|---|
| none | 34 | 11 | 0 | 69 | 115 |
| policy_open | 61 | 17 | 0 | 97 | 186 |
| policy_closed | **23** | **13** (184 counted) | 171 | 74 | 184 |
| wise | 69 | 12 (44 counted) | 32 | 110 | 157 |
| policy | 56 | 14 (38 counted) | 24 | 97 | 167 |

- Closed has the **fewest** hardship deaths of any player, and fewer departures than open.
- Wise's "113 deaths" against none's 45 carries the same error. Corrected, it is 81 against 45: still worse, about half the gap.
- Arrivals barely depend on the answer (closed 184, open 186). The region keeps sending families, and closed sends them all back.
- **Closed does beat open once:** rocky highland start 0, 25 people against 4 (open lost 20 to hunger after growing to 11 households). Open also falls on marginal start 2: 27 people at year 3, 9 at year 6, with 15 hunger deaths.
- So the open half of the trade-off is real: fast growth overruns poor land. The closed half, culture in exchange for size, is what's missing.

## 2. Three collapses traced against their open twins (monthly attention lines)

Each pair is the same site and start, identical until the first newcomer.

| Pair | Shared start | Closed after the split | Open after the split |
|---|---|---|---|
| fertile_valley s2 | Year-one hunger, 22 → 13 people by month 5 | 4-8 households for 5 years. Newcomers come and go each council (21 turned away). "Workplaces stand empty" in nearly every month. Stays Hamlet. Food fails at month 61 with 5 households, families leave in a cascade, empty at month 71. | 5 → 23 households, Village at month 36, 82 people. Food is thin at the end (2.5 days), but size absorbs it. |
| forested s2 | Identical to month 6 | 7 → 13 households (formation plus newcomers waiting for their council), Village at month 24, meeting hall. Took callings: quarry, carver, sculptor. One toolmaker. Month 57: tools running out, workplaces wearing down. Month 60: food out. Month 63: 7 families leaving. Ends with 2 people (hunger 6, cold 2). | Same single toolmaker, and tools also run short at month 66, but 30 households carry it. 117 people. |
| balanced s2 | Collapse to 3 households and 5 people by month 6 | 2-4 households for 4 years, 11 turned away. Tools running out from month 24. Empty by month 54. | 3 → 16 households, 64 people. |

**The wall is too few working adults, behind a single supplier. It isn't succession.**
- Surviving closed towns run 1 toolmaker and 1-2 woodcutters (TOWN `trades`), and their shortage days pile up on those trades.
- New households in town come only from the founders' grown children, and few of those form a family within 6 years.
- Closed reaches Village in 5 of 15 towns (it needs 10+ households). So it rarely gets a Speaker, a meeting hall or the quota.

## 3. Does the stand-in play "closed" as the owner means it?

**Consistent with the owner's intent:**
- it turns away newcomers;
- it builds no homes for settlers (`SETTLER` is a regional family blocked for want of a house);
- it answers relief, work and callings as wise does;
- it keeps trading at the market (half its food comes from outside in balanced s0);
- it leaves outsider marriage open.

**Not what a sensible insular player would do:**
- **Total refusal at any size.** It turned newcomers away with 2 households, empty workplaces and tools running out (balanced s2). An insular player still wants the town to exist. "Active rejection" doesn't require refusing to the last family.
- **No gate.** Under FL3 a newcomer lives in town until the council (about a season), holds a house and takes up work, then "leaves at once". The workplace stands empty and the house sat occupied all season.
  - The game offers no refusal at arrival, so closed pays the churn about 11 times a town over 6 years.
- **No partial tool where closed lives.**
  - The Hamlet rules only say yes, so every turn-away is by hand.
  - The quota is Village-only, and screening by "our ways" is Early Town only.
  - A closed player stuck at Hamlet has one answer: refuse everyone.
- **Shared with wise, not specific to closed:** the callings rule pulled hands into quarry, carver and sculptor in a 12-household town (forested s2).

**Verdict:** the stand-in is a fair test of *total* refusal, and total refusal is not a viable playthrough. It is not a fair test of an *insulated* town.

## 4. What an insulated town needs for its payoff to be real

| Payoff path | Status | Why it doesn't show now |
|---|---|---|
| Growth by births and in-marriage | Exists (`household.gd` cohorts, `city.gd` births and marriage, outsider marriage after a cultural wait) | Slower than the run: a child born in year 1 is an adult around year 6-7. Clannish families wait 12 more months to marry out (`culture_effects.gd`), which slows them further. |
| Craft depth through lineage | Exists (`household_economy.gd`: children inherit `INHERITED_SHARE` of a parent's proficiency) | Needs new households from the town's own children, so it is invisible within 6 years. |
| Heed from ties | **Weak.** `get_receptiveness` reads deference, trust, labour values, dispositions toward respected voices, and the Speaker's lead. | Trust falls with hunger and refused relief. The Speaker needs Village. Nothing reads how far a family shares the town's ways. |
| Shared ways → culture strength | **Missing.** There is no feedback from a closed policy to values (addition (b), still an owner call). | Founders' share only rises through the absence of dilution, which is +0.13 in 6 years. |
| Partial insulation (a dial, not a switch) | **Missing at Hamlet.** Quota at Village, culture screening at Early Town. | Closed can't keep a floor of hands while staying insular. |
| Tier access | Tied to size (Village 10+ households). | Insular towns are shut out of the institutions their payoff runs through (Speaker, hall). |

None of these is solved by an advantage. Each pays only through who lives in the town, and fragility stays: one toolmaker is still one toolmaker.

## 5. Options for the owner

**A. Measure it fairly before designing** (no game change).
- Fix the old-age count: subtract the day's turn-aways, and report households and people apart.
- Run 12 years with `--every-year`, so the town's own children can form families.
- Add a by-hand `closed_selective` stand-in: welcome a newcomer only while food holds 30 days and the family holds at least two of the town's defining values (`CultureValues.get_defining_values`, already in the newcomer's reading). Turn away everyone else.
- Cost: S in the test, and about 7-9 hours of runs. Risk: low. It may show that total refusal stays bad and selective is enough, which is a design answer in itself.

**B. Selective insulation from Hamlet.**
- The newcomer rule gets two things at Hamlet:
  - the "shares our ways" condition, needing a held wisdom (`GuidingWisdom`) as its institution;
  - a yearly quota.
- "Closed" becomes a dial: only our kind, at most N a year.
- Cost: S-M (the `TownPolicies` readings exist). Risk: it moves the approved tier table (owner call), and it narrows the culture gap, because like-minded newcomers still dilute a little.

**C. Shared ways feed heed.**
- `get_receptiveness` reads how many of the town's defining values a family shares, and its kin in town.
- A homogeneous town heeds the player more because of who lives there, never because of the policy, and an open town less.
- Cost: M, cross-system: every appeal and every player is affected, so it needs a rebalance check. Risk: it can drift into a homogeneity bonus. It must not touch food or work output (economic fragility principle). It is a new effect, so it is an owner call like (b).

**Recommendation: A now, B next if A supports it, C only if needed.**
- A comes first because two of the three headline findings (deaths, "loses everywhere" at 6 years) are partly artefacts, and B's premise can be tested by hand with no game change.
- Then B, if `closed_selective` survives as often as `none` with founders' share at least 0.15 above open.
- C only if, at year 12, the survivors' heed is still not above open's.

## 6. Cheapest measure for A

- **Already free:** the corrected deaths table above (re-read from the existing TOWN lines).
- **One batch:**
  - Setup: fe5f190 plus the old-age fix, and one new TOWN field, households formed in town.
  - Scale: 5 sites x 3 starts, 12 years, `--every-year`, `--compact=shared`.
  - Players: none, policy_open, policy_closed, closed_selective (60 towns).
- **Targets, fixed before running:**
  1. Closed and selective have no more hardship deaths per 100 person-years than open.
  2. Closed forms at least 3 households in town between years 6 and 12 (median town).
  3. Selective: towns ok at least none's on at least one site kind; people at least 50% of open; founders' share at least 0.15 above open on survivors.
  4. Selective's survivors' mean heed at year 12, against open's, decides whether C is needed.

## Owner calls

1. Is "closed" total refusal, or "only our kind" (selective)? Recommendation: selective. Total refusal stays possible, as the extreme of the dial.
2. Screening by "our ways" at Hamlet with a held wisdom as its institution, rather than at Early Town (changes the POL1 tier table).
3. C, or addition (b): a new effect tying culture to policy. Hold until A's 12-year result.
