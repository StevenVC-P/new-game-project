# Town Interface

The town view's interface after the redesign of 2026-10-30 (owner brief: make the household simulation understandable without hiding it). The map stays the centre; a top bar says where and when; a sidebar with up to four pages (which ones depends on the town's rules, `TownSidebar.get_tabs`) answers what is happening, why, what families are doing and why, and what the player can do about it.

**The look** (2026-12-28, after the owner's playtest): parchment, forest green and brass, the same as every other panel, drawn by `UiKit`. What was built and why: `docs/OPENING_PLAYTEST.md`.

## Layout

- **Top bar:** Back, the town and its stage, the date, the clock (the active button is the state: "Paused", 1x, 3x, 10x), the town's status chips (people, food in days, free homes, labor; alerts while they matter), Menu. Groups are divided by thin rules; the old "Speed:" label is gone because the buttons say it.
- **Map:** unchanged: pan, zoom, select, place. Selecting a house still opens its card on the map, now short; the family's details open in the sidebar.
- **Sidebar:** docked right, a fifth of the window between 320 and 400 pixels (384 at 1920x1080, 320 at 1366x768). Tabs at the top, a scrolling page (wheel, or drag the thin bar), and a footer: the tool in hand (what, cost, whether the ground under the cursor takes it, Stop and Catalog buttons) or, with no tool, the ground under the cursor in words.

## Pages

| Page | Answers | Reads |
|---|---|---|
| **Overview** (default) | Is the town all right? What needs me? What is everyone doing? | `SettlementStage`, `City.get_pressure_summary` and `get_need_pressure_summary`, `TownDefense`, `TownTrade`, `TownConstruction`, households' `initiative_note`/`social_note`, notices from land, ambitions, trade, defense |
| **Families** | Who are they, what are they doing, what do they want, and why did they decide that? | `FamilyAmbitions`, `FamilyInitiative` (holding, notes, `predict_improvement`), `HouseholdRosterHelper.get_card_lines`, `HouseholdCharacter`, `HouseholdMigration`, lifecycle helper |
| **Planning** | Where may things go, what can the community pay for, what is being built? | `HomeSites` (residential land, room, families waiting), `BuildMenuHelper` catalog, `EconomyBalance.get_build_cost`, `TownConstruction.can_supply`, plots, marked woods and fields, work ground |
| **Community** | How do I lead families who decide for themselves? | `CommunityPriority` (families' views, backing, warnings, decisions tipped), `TownInfluence` (priority, stores rule, reserve, counters), `TownSocial` (norms, incentive, honours, voices, trust, disputes) |

- **Overview:** the stage card (what still stands between this stage and the next); status rows for food, shelter, work, tools, upkeep, wanted goods, building, newcomers, each with a word and a glyph; **Needs attention**, cards sorted most pressing first, each with the cause in words and a suggested action that is a real tool or appeal (hunger, bandits, families leaving, a trader's lots, housing and plots, falling food, tools, upkeep, empty workplaces, quarrels over land, clothing); **Current activity** (sites, recent completions, recent family decisions grouped when alike, notices); collapsed **Stores and figures** (every stock, every pressure's raw detail, every need bucket, shelter counts) and **Chronicle**.
- **Families:** families in trouble first, then by arrival. A card: calling and what it does today, its home (and, while it has no site, why it cannot build), what it wants or that it is content, temperament, and the last decision in its own words. Clicking a card (or selecting its house on the map) opens it: the decision with its date, why it chose its home site, how it would answer investment being put first and how it takes the current priority, with reasons, temperament, convictions, standing and trust, ties, memories, value changes, lifecycle; buttons to show it on the map and to honour it.
- **Planning:** **Designate** (residential land while families lead: mark, prefer, clear; home plots, work ground while families lead, clear woods, till land); while families lead, **Shared works** (road, storehouse, watch post, with cost, shortcut, and a dot when the stores can supply it now or a triangle when it waits for materials) and, folded away, **Commission a building (optional)** (every other building, by category: placing a family's building directly, for when one is wanted just there); under the classic rules **Commission**, the whole catalog; **Encourage** (a pointer to Community), **Underway** (every site, who asked, who pays), and the keyboard shortcuts.
- **Planning, with commissions on (C2a, `TownCommissions`; `-- --commissions` or the meta `c2_commissions`):** first on the page, **Commission a common work**: the storehouse with its cost (materials under the chosen material, family-days, days for a full crew) and a button per area ("Among the homes (12)", the count being its clear sites today); pointing at a button lights the area and its clear sites on the map (the lens panel reads "Commission area lens"), clicking commissions it. At most two are open; commissions waiting to be sited are listed under it with **Withdraw it**, and one being built shows its one card in **Underway** (who commissioned it and when, the area, who sited it, where and why, the cost, then the stage). The council card adds **Commission a common work** (to the Planning page) and two lines (food under a roof; what is commissioned). The Overview's notices show a commission waiting for clear ground, and one finished in the last 30 days with its helpers and days. C2b: a card for each work the town can commission (storehouse, watch post, the well under `urb1_water`, the meeting hall under policies). **Shared works** keeps only the road row; the storehouse, watch post, well and hall rows and the optional **Commission a building** expander are gone, and the keys T and O (and a map click with those tools) do nothing (the meta `c2_direct_placement` brings them back). The council's lines add the readings that argue for each commons (families walking far for water, raids, rules waiting for a meeting hall). A family may bring a petition, "Household 3 asks for a well near its home", answered **Commission it** (the area is near that family's home) or **Not now**.
- **Overview, in every town with a map:** after the settlement summary, **How families live** (`HomeLadder`): homes on each rung, then up to four needs homes lack, slipping homes first, each with what answers it and a button to plan that building. Each family's card on **Families** says its rung and what it lacks; gold pips on each home on the map show its rung (amber while it slips).
- **Community:** **Guiding wisdom** (the leader's title and slots; each wisdom held with its meaning, how many families support it or have reservations, what families did about it, and the qualities and counter-qualities appearing; how each family takes it, with reasons; the wisdoms still to choose, which stay once chosen; docs/GUIDING_WISDOM.md), **Community priority** (one of no priority, food security, permanent housing, productive investment, cooperation, with what it asks; how many times the community changed its mind lately; the warnings for it under the current stores rule; how the town takes it: backing, who supports, does not mind or opposes, and the decisions it has tipped; each family's stance with its reasons; how the town would take each of the others; asks left from a town saved under the four work asks), **Shared resources** (the stores rule as two choices, what is always kept back, how often it held a family back), **Customs forming** (each expectation as families keep to it, and the wisdom that asks it; read-only), **Recognition and incentives** (reward helping; honour the selected family in four kinds), **The gathering** (respected voices, trust, how often the community changed its mind). Where petitions are on, a collapsed **Policies** line sits under the page's first sentence; its first card is the **Standing policies** switch (On / Off, the town's saved choice, off by default; `set_policies`), and while policies are off it is the only thing there ("Policies (off)"). With policies on, the line reads ("Policies (2 active, 1 to review)"): settings the player comes back to, not something always on screen. Opened, it holds a heed reading (families' mean receptiveness to the community's asks, and the share of their values the founders held), rules up for review first, then rows by tier: each Hamlet rule (newcomers, homes for settlers, relief) as a card with its rule in one line, its state (active, not set, suspended, paused for want of the gathering or a compact, locked) and last season's tally (yes, no, passed to you, misfires), and under it a **Change the rule** expander (fewer or more days, suspend or resume, remove, keep it when under review, the last two seasons' answers with the reading then and now); Village by-laws and Town offices as locked cards saying what they will hold and what unlocks them. Once the Village tier unlocks (POL1b), its by-laws are rows under their own heading (backing work, callings), after a line saying whether the town has the meeting hall that keeps them; a Hamlet rule using a by-law's settings is tagged "by-law"; and a rule's expander adds, from Village, steppers for each condition, adding or dropping readings (up to three), the newcomer quota or relief budget, and **Else ask me** or **Else turn them away** (the kind's other answer). The Planning page's shared works offer the meeting hall only with policies on. The council card adds one line ("Policies: 3 active, 1 to review", and a tier's unlock once, and each rule paused for want of its institution) and a **Review policies** button only when a rule is up for review; it, a passed-up petition's **Open the rule**, and a misfire notice's **Open this rule** all send `show_policies`, which opens the section at those rules. A rule's answers and misfires show on the Overview as notices just below Needs attention, not in it: they never pause and aren't decisions. A town under the retired builder rules has no Community page (owner, 2026-11-16, `docs/archive/BUILDER_DIRECTION.md`); `TownSidebar.get_tabs` leaves it out unless families lead.

## Information Levels

1. **Immediate:** top bar chips, the Overview's status rows and attention cards.
2. **Contextual:** the Families card in focus, the Planning catalog and footer, the map's building cards.
3. **Advanced:** the collapsed sections ("Stores and figures", "Chronicle", "How each family sees it", "How the town would take the others", "Keyboard shortcuts"), status tooltips in the top bar, and the developer panels F4 (town pressures) and F3 (household inspector), unchanged.

Status is never colour alone: good is a dot, caution a triangle, alert a diamond, information a ring, neutral a dash, and the words say it too. Toggles show a ticked box.

## Components

All in `scripts/ui/town_sidebar/`:

- `town_sidebar.gd` (`TownSidebar`, a clipped `Control` under `main.gd`, drawn below main.gd's own drawing so tooltips and popups stay on top): tabs, scroll, open sections, the family in focus, the footer. `main.gd` calls `update(context, footer)` each frame, forwards mouse buttons and motion, and carries out the action a click returns (`apply_city_action`). The panel handles its own actions (page, sections, focus).
- `*_page.gd` (`SidebarOverviewPage`, `SidebarFamiliesPage`, `SidebarPlanningPage`, `SidebarCommunityPage`): `static func build(context) -> Array` of plain blocks. Pages read the town and never change it (tested), caches included: the Community page works the backing out afresh rather than through `get_town_backing`, whose weekly cache families act on.
- `sidebar_painter.gd` (`SidebarPainter`): lays blocks out into drawing primitives once and draws them each frame; block kinds are listed at the top of the file.
- `decision_cards.gd` (`SidebarDecisions`): **one decision at a glance.** A card shows its first words and its answers, and each answer carries what follows from it (a button's `detail`, or a line that starts with the button's own words). The rest opens under "Why, and what follows". The three most pressing matters stand open, plus anything at priority 95 or above; the others wait behind one line. Cards with no answer are "Word about town". The number on the tab counts only matters that want an answer and have a priority of 50 or more. Pausing and the tests still read the whole list from `get_attention`.

**The guided first year** (`FirstYearGuide`): eleven steps in a founder's voice, from "what do you need?" to the year's end, with the town's own figures. A small green pointer under a tab shows where a step leads. A step whose season has passed is let go, and so is one left standing for 20 days, and "I know my way, thank you" ends it for good. It never pauses the game.

**The first year's list** (`SidebarFirstYear`, `first_spring.gd`): promises, food, homes and winter, nearest first, from the first morning to the year's end; what it lists isn't repeated under Needs attention. **The charter** opens on its own sheet (`scripts/ui/charter_window.gd`). **Faces** (`FamilyFaces`) come from a family's name, age and number, and nothing is saved.

**Every press is answered** (`SidebarAnswerNote`): what it did, in green at the foot of the panel, until the next press or ten days pass. The first stranger to play pressed "Ask families for wool", saw the button go and never knew whether anyone had been asked. A new action that needs more than "You chose ..." gets its own sentence there.

**The town's course** opens the Community page: what comes first, what families give (each good with its own - and +), what they may draw, and the town's wisdom. The rest of the page is what follows from those four.

**Before founding** (`FirstSites`): the regional map flags three surveyed places near the view, by the water, on good soil, and with timber and stone, and says what each would feed and burn. None is deadly or short of firewood. No day passes until there is a town.

**Dates** are the calendar's, as in the top bar (`SettlementStage.get_date`), never days since the founding.

**In the Families list** a family is its work, the one thing pressing on it and its temper. The rest opens with a click.

Pages are rebuilt when the day changes, after a click, and otherwise twice a second, not every frame (a family's outlook prediction is a full desire evaluation).

**Growing with the settlement:** a new page is a script with `build` and a line in `TownSidebar.TABS`. Later stages are expected to add pages (districts, institutions, regional view) and to aggregate the Families page (by lineage, House, or district) once a town has more families than a list reads well; the components need no change for either.

## Decisions And Judgment Calls (open to veto)

- **L opens the Families page** (and back) instead of the roster overlay over the map; **Tab / Shift+Tab** change pages. Every other key is unchanged; `tests/town_sidebar_validation.gd` presses each shortcut the Planning page lists.
- **Z shows the map's lenses** (sprint GEO1a): soil, water, woods, stone & clay, pasture, then the plain map; Esc also returns to it. It is listed under the Planning page's shortcuts (`SidebarPlanningPage.LENS_KEY`); being no tool, it is pressed by `tests/town_lenses_validation.gd`, not the sidebar's shortcut test. The lens's legend and summary sit in a panel at the map's lower left (`docs/TOWN_MAP.md`, Lenses).
- **The house card on the map is short** (temperament and a pointer to Families); its social lines moved to the sidebar, which opens on the family whose house is selected.
- **A click on the sidebar no longer clears the map's selection**; Esc and right click still do.
- **The catalog folds away while families lead** (owner, 2026-10-31): land and shared works lead the Planning page; a family's own buildings are an optional commission, closed by default. Every tool and shortcut still works.
- **Nothing in hand at the start** (2026-10-31): the game used to open with the House tool picked up, so a stray click on the town planned a house; now the player picks a tool first.
- **Short priority and land buttons** ("Food", "Housing", "Mark", "Prefer"): the full names did not fit the 320-pixel sidebar; the card's tag and text give them in full.
- **Food in the top bar** as days at today's rate, coloured by the town's own food pressure. The chips spell out what they count where there is room, and shorten where there isn't.
- **A young town opens near** (`TownMapView.look_at_homes`), a larger one whole.
- **Status words** follow the simulation's own pressure states (food "Growing / Steady / Declining / Run out" from `get_food_pressure`); no new thresholds were invented for the interface.
- **Trading and the militia** moved into Needs attention, because both are time-bound decisions; the militia key (M) is unchanged.

## Missing Simulation Data

What the interface would show if the simulation recorded it:

- **Family names.** Households are "Household N"; there are no surnames or House names yet.
- **A history of decisions.** Each family keeps only its latest initiative note and social note; a log would let the Families page show how its choices changed.
- **Who answered an appeal.** The priority counts the decisions it tipped by kind (improvements, help, long days) and a family remembers its first sacrifice in a while, but a family's choice of work is not counted as swayed, and norms keep only acceptance; results are mostly aggregate.
- **Current intention outside the influence model.** Under the classic rules families record no decisions, and families' wants are limited to the three ambitions.
- **Town events.** Beyond the chronicle's firsts and recent completions, there is no event log (arrivals, departures by name, quarrels settled), so Current activity draws on notes and notices.
- **A food forecast.** Days of food is today's stock over today's consumption; the season's harvest to come is not projected.

## Remaining Work

1. Owner playtest of the layout and wording, especially Needs attention's choices and the Families page's length.
2. Hover tooltips inside the sidebar (status rows explaining their figures without opening Stores and figures).
3. A statistics view with history (resource trends over seasons) for Level 3.
4. Selected workplaces and sites in the sidebar beside the map card, so the card can shrink further.
5. Filters and grouping on the Families page for large towns.
6. Interface scale for small or very large windows, and keyboard navigation inside the sidebar.
