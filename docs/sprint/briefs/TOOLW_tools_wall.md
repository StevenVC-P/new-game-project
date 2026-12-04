# The tools wall, made foreseeable and answerable (brief TOOLW, 2026-12-03)
Status: proposed. Design only; no game code changed. Evidence: `docs/sprint/results/OPEN1_trace.md`; earlier tool work: `TOOLS1_tool_collapse.md`, `TOOLR_tool_reserve.md`.

## The problem
At about 25 households and 100 people, a town's tool upkeep outgrows its toolmakers. The traced open town needed 39-60 tools a month from month 56 and had 3 toolmakers making about 50 (none in winter). The stock drained for 26 months, then maintenance collapsed and famine followed. Four of six hands-off towns of that size crash too. The wall stays (BOARD Decisions, POL1d player-first: trouble seen coming, with levers that respond). This brief makes it visible early and gives the player ways to answer it.

### Why the toolmaker count never rises (from the code)
Every route to a fourth toolmaker is shut while any family makes tools:
1. **New families' first choice is pushed away.** `FamilyInitiative.get_work_desire` (family_initiative.gd:351-360), tools branch: with toolmakers at work the only term is "others already make tools", −2.5 per producer (−7.5 at three). No term reads upkeep against making. Food has one ("the town grows less food than it eats", +3.0); tools don't.
2. **The essential shortage never fires.** `get_shortage` (line 594) returns 0 whenever `count_producers > 0`, by the owner's narrow-recognition rule (2026-11-01, `docs/AUTONOMOUS_OCCUPATIONS.md` §3). So the shortage work term, the `essential_shortage` review trigger (`OccupationReview.get_danger`) and the work petition all stay silent.
3. **The work petition needs zero makers.** `TownPetitions.find_work` (town_petitions.gd:363) skips a good if `count_producers > 0`, so a deficit with three makers never reaches the player, and the Village backing by-law has nothing to answer.
4. **Reviews don't see it either.** `get_waiting_risk(tools)` (line 920) reads risk only below 10 tools. So a well-fed farm family never gets the "oversupplied while short elsewhere" review until the store is already empty.
5. **Reviews push toolmakers out.** `OccupationReview.is_oversupplied` calls any toolmaker "oversupplied" once two others make tools (`OTHER_PRODUCERS_PLENTY`). That counts makers, not need. With three, each one gets a review reason to leave once another good looks short. Expected, not traced.
6. **No building blocks it.** Toolmaking starts as hand work, the tool mender: 3 build days, no materials, built by the family itself (`BuildingTiers.TIER0_TO_TIER1`). Families improve it to a toolmaker themselves (10 wood, no tools). The player's levers already exist and already work: backing (the work petition), the focused appeal, and planning a tool mender (`TOOL_MENDER_BUTTON`). **A player-provided building is not the right lever.** The petition is: it is a decision about a named family and what it leaves.

### Why the warning comes late (from the code)
- "Tools are running out" (`SidebarOverviewPage`, overview_page.gd:334-341) is the **danger** level of `City.get_tool_pressure` (city.gd:2300): tools at 0 **or any workplace below half its upkeep**. That is the wall itself, not a warning.
- The **warning** level ("Tools are low") needs tools under the summed upkeep cost (about 40) or a 15-day trend below −0.25 a day. The trend comes from `resource_history`, which only `main.gd` records (main.gd:1796), so it is **always 0 in the harness**. In OPEN1's balanced 1 open attention log, "Tools are low" never shows. In play the trend is a 15-day window over lumpy upkeep, so it would flicker each winter in healthy towns and read "1233 tools stored" while it does. Harness and play disagree, and neither gives a credible early reading.
- Nothing shows what one new family's work adds to upkeep, so the newcomer card (the growth decision) shows food days and houses but nothing about tools.

## The player's decision
- **Growth against the tools that keep it working** (each council, and each newcomer or settler petition): welcome this family now, or wait until the toolmakers catch up? The newcomer card and the welcome rule show "tools hold N months".
- **Which family turns to toolmaking** (a few times a year in a growing town): the work petition names a family and what it makes now. Backing a farmer costs a farm's food for a year or two while its tool mender is improved. Backing a woodcutter costs wood, the toolmakers' input.
- **Standing answers** (Village): add a tools reading to the newcomer and settler by-laws, and let the backing by-law back tools on a deficit. That is cheaper attention, but rules misfire, and their review shows it.
- No dominant answer: stopping growth keeps the tools but loses the people (closed towns die small, POL1dM). Backing every petition costs food workers. Ignoring it hits the wall. The right mix depends on the stock, the season, the wood, and who is free.
- **What families do on their own:** nothing new in milestone 1 (leadership matters). Milestone 2 tests a weak response of their own (slice 4), kept only if hands-off towns still hit the wall.

## How it works
**1. A tools outlook (reader; meta-independent, pure).** `ToolOutlook` (new static, `scripts/domain/tool_outlook.gd`) derives from saved state only. It uses no RNG and no `_flows` (unsaved, so it empties on load), and it writes nothing.
- **Use a month:** `FamilyInitiative.get_use(city, "tools", 360) / 12`. This is upkeep after grace plus the tools workshops consume, the same count `get_shortage` uses.
- **Making a month:** `get_working_output(city, "tools") × 30`, averaged over the year. Winter counts only as far as the community's wood beyond the hearths' winter need (`TownFuel.get_need_over`) covers the toolmakers' 2 wood a tool, capped at 1. Today that is usually 0: OPEN1, and TOOLR's 270 of 270 days idle.
- **Balance** = making − use. **Cover months** = the town's tools ÷ (−balance) while the balance is negative; otherwise "keeps up".
- **Per maker:** about how many workplaces one toolmaker keeps in tools (a toolmaker's year-averaged making ÷ the mean workplace upkeep a month). For the cards: "one toolmaker keeps about K workplaces; the town has W".
- Memoised with FamilyInitiative's memo when one is open, and once a day for the UI.

**2. The warning (meta `tools_outlook`).**
- **Overview card "Tools will run short"** (caution, priority 50). It shows when the balance is negative and cover is under `TOOL_OUTLOOK_WARN_MONTHS` (24). It replaces the "Tools are low" warning-level card under the meta. "Tools are running out" (danger) stays as it is.
- **Card lines:** "Workplaces use about X tools a month; toolmakers make about Y, and none in winter while the hearths need the wood. The N tools in store last about M months at this size." Then: "One toolmaker keeps about K workplaces in tools; the town has W."
- **Card buttons:** `get_tool_responses`, extended so the appeal and the tool-mender plan are offered while makers > 0 too.
- **Status bar chip** ("Tools 14 mo", caution) while the card shows, with the same lines in its tooltip.
- **Newcomer and settler cards:** a reading `tools_months` in `TownPetitions.get_reading`, and the line "Tools hold about M months; each family's work adds about 1.3 a month to upkeep".
- **Policy reading "tools"** for the newcomer and settler by-laws (Village; `POLICY_READINGS`, steps 6/12/24/36 months, default 12). A rule that doesn't use it is unchanged.

**3. Answerable (meta `tools_deficit_work`).**
- `find_work`: tools are also petitioned when makers > 0, the balance is negative and cover is under `TOOL_WORK_PETITION_MONTHS` (12). Food and wood are unchanged.
- The backer is chosen as today (a sole producer of an essential is never asked). The petition waits for the season's council, one tools backing at a time (existing `has_open` and `backed_activity` checks).
- **Its card:** "N families make tools, but the workplaces use X a month against Y made; the store lasts about M months." Then its present work, as today.
- **The backing by-law's "shortage" reading for tools** becomes the deficit share (−balance ÷ use) when makers > 0. Misfire: "ran out of tools after declining" (existing).

**4. Families' own response (meta `tools_deficit_initiative`; milestone 2, separate arm).**
- **Tools branch of `get_work_desire`:** while the balance is negative, drop the "others already make tools" penalty and add `TOOL_DEFICIT_WEIGHT` (2.0) × deficit share, "the town's workplaces use more tools than are made". This mirrors food's ratio term at a lower weight.
- **`get_waiting_risk(tools)`:** 0.5 while cover is under 12 months and the balance is negative, so oversupplied farms reach a review.
- **`OccupationReview.is_oversupplied`:** a toolmaker is not oversupplied while the balance is negative.
- `get_shortage` is not touched, so the owner's narrow rule stands. No new review trigger.

**5. Harness stand-ins (`tests/sim/divergence_check.gd`, flag `--tools-gate`).** For `policy_open` and `policy` (the wise player's rules, the director's "wise"), weekly, through the game's own controls:
- **Hamlet:** suspend the newcomer and settler rules while cover < 18 months with a negative balance; resume at 24 or more.
- **Village:** add the "tools" reading at 18 to those by-laws instead.
- **By hand** (`choose_wisely`): newcomer and settler need cover ≥ 18 too.
- **Work petitions for tools** are backed, as `choose_wisely` already backs work.
- `none` stays hands-off: its petitions lapse.

## Systems it touches
- **Reader:** new `scripts/domain/tool_outlook.gd`; numbers in `economy_balance.gd` (new section: `TOOL_OUTLOOK_WARN_MONTHS` 24, `TOOL_WORK_PETITION_MONTHS` 12, `TOOL_DEFICIT_WEIGHT` 2.0, `TOOL_OUTLOOK_READING_STEPS`).
- **Surfaces:** `scripts/ui/town_sidebar/overview_page.gd`, `scripts/ui/town_status_bar.gd`, `town_petitions.gd` (readings, cards, `find_work`), `town_policies.gd` (reading name and test), `POLICY_READINGS`.
- **Decisions:** `family_initiative.gd`, `occupation_review.gd`.
- **Goods:** no goods move differently; nothing new goes through `TownLedger`.
- **Saves:** no save fields; all switches are city metas (2026-11-28 convention). `main.gd` untouched. No rates change.

## Scale
Per-town reads only. The reader walks buildings once (as `count_use` already does), memoised per pass and per day. That is about 40 buildings at 20 households, 400 at 200 and 4,000 at 2,000: under a millisecond a day. No per-family loop is added. The decision terms add one memoised read per weighing.

## Grounding
Game convention. No rates change. The reader shows numbers the game already uses, and history matters only if a later sprint retunes toolmaking.

## First milestone (slices for a sonnet engineer)
1. **Reader and replay check** (`tool_outlook.gd`, `economy_balance.gd`, `tests/tool_outlook_validation.gd`; read-only: add `cover_months`, `balance` and `per_maker` to `tests/sim/open1_trace.gd`'s monthly line).
   - Gate: replay OPEN1's traced town (balanced 1 `policy_open`, commit as OPEN1) and a none town that never crashes. Report months from first cover < 24 to the wall, and how many months the healthy town would show the card.
   - **Stop and report before slice 2 if the lead is under 12 months or the healthy town reads short most of the time.**
2. **Warning surfaces**, `tools_outlook` (overview_page, town_status_bar, town_petitions readings and cards, town_policies plus `POLICY_READINGS`; extend the sidebar test and `tests/town_policies_validation.gd`: rules without the reading unchanged).
3. **Deficit work petition**, `tools_deficit_work` (town_petitions `find_work`, WORK reading and card, the by-law's shortage reading; a validation town with three makers and a deficit gets a petition; with the meta off, no petition).
4. **Families' response**, `tools_deficit_initiative` (family_initiative, occupation_review). Milestone 2, built with the first and measured separately.
5. **Stand-in gate**, `--tools-gate` (divergence_check only; without the flag the stand-ins play byte-identically). Add to the TOWN line: `tools_cover_months`, `tools_balance`, `toolmakers`, and tools work petitions brought, backed and taken up (from `petition_counts`).
- With every meta off, the pinned reference towns keep their md5s.

**For an opus review (cross-system):**
- (a) Slices 3+4 together: `find_work`, by-laws, `get_work_desire`, `get_waiting_risk` and `is_oversupplied` all read one balance. Check for loops: a backed farmer leaves a farm, the food ratio falls, farms are no longer oversupplied, and toolmakers lose their review reason. Check the order with existing triggers.
- (b) The reader's winter share reads `TownFuel` (fuel reserve, FUEL1's `fuel_reserve_ahead`, W2/W4): it must stay pure and match what `apply_input_output_production` actually lets toolmakers draw.
- (c) The policy reading's misfire and review path in `town_policies.gd`.

## Measures (fixed before running)
- **Design:** POL1dM's. 5 sites x 3 starts, 12 years, ordinary, `--compact=shared --meta=pol1a_policies --every-year --attention-log`; stand-ins `none`, `policy_open` (open) and `policy` (wise).
- **Arms, matched by site and start:**
  - **OFF:** today.
  - **ON:** adds `tools_outlook,tools_deficit_work` and `--tools-gate`.
  - **GATE:** `--tools-gate` alone, open only, 15 towns; OPEN1 fix 1. It tells stopping growth apart from the petition's answer.
  - **Milestone 2, ON+I:** ON plus `tools_deficit_initiative`, none and open only.
- **Collapse:** a year with 8+ hardship deaths (OPEN1's definition).
- **Targets:**
  1. Open's year-12 people up and collapses down, ON vs OFF (paired sign test on changes of 5+ people, p < 0.05; collapses counted per town).
  2. **Lead time:** the first onset of "Tools will run short" in the run up to "Food has run out" is at least 12 months earlier in most (≥ 2/3) collapsing towns in ON. Read from the attention logs.
  3. **No crying wolf:** in towns that never collapse, the card shows in under 25% of months. Today "Workplaces stand empty" sits on for years; that is the failure to avoid.
  4. **The wall stays for the unled:** ON `none` still crashes in at least 3 of the towns that reach about 25 households. The led/unled gap (open minus none, and wise minus none: year-12 people, hardship deaths per 100 person-years) is wider in ON than in OFF. For ON+I the same test decides whether `tools_deficit_initiative` is kept.
  5. **No dominant setting:** among none, open and wise in ON, none beats the others on year-12 people, hardship deaths and founders' share all at once. Open should win people and lose founders' share.
  6. **GATE against ON for open:** if GATE equals ON on people, the petition isn't doing the answering. Report it; don't tune.
- **Costs to watch:**
  - food ratio and farm count after backings (farmers moved);
  - work petitions a council (pauses);
  - tick ms at equal size;
  - toolmakers' tenure (slice 4's oversupply change).

## Owner calls (direction only)
1. **Families' own response to a tools deficit** (OPEN1 fix 3): should a town fix its tools by itself, or only when led?
   - *Recommendation:* the answer comes through the player: the warning, backing a named family, and the growth rules. Families' own response stays a measured option, kept only if hands-off towns still hit the wall (target 4).
   - It does not reopen narrow shortage recognition: `get_shortage` is unchanged.
2. Not raised here: whether toolmakers may draw on the hearths' winter wood (TOOLR's open point, survival first). The reader counts winter honestly. Winter idling stays a reason the wall is sharp, and W2 is an existing lever the card can point to.

## Risks and the cheapest check
- **Riskiest assumption: a state-based projection reads short 12+ months before the wall without crying wolf in healthy towns.** It projects at today's size, so a growing town drains faster than it reads (at OPEN1's month 78: about 8 months read, 4 actual). The winter share may also misjudge. Check: slice 1's replay of the traced town plus one healthy none town, read-only, before any surface is built.
- **Answers may come too slowly.** Work petitions wait for the season's council, one tools backing at a time. A tool mender makes a third of a toolmaker until improved. With a 12-month lead that is 3-4 backings before the wall, against a deficit of 10-35 a month, so the wall may still win. If so, the measure shows it. Lead time and the gate are the player's other answers; don't add speed by rule.
- **Card fatigue:** already high ("Workplaces stand empty" on for years). Target 3 guards it.
- **Harness/play mismatch** in today's warning (`resource_history` only recorded in `main.gd`). The new card doesn't read it; leave the old trend as it is.
