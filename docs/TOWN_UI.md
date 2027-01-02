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
- **Families** (rebuilt 2026-12-28, `docs/MENU_REVIEW.md`): a list, or one family in its place, never both. **The list:** a box to type a name in, a filter (all, in trouble, without a home, without work), an order (who needs you, name, work, size), and a short card each: face, name, work, the one thing pressing on it. **One family:** a pager (All families, back, next, "3 of 6"), its portrait and facts, *Why this work?* with the decision, its date and each reason once, what it needs now, today's conditions kept apart from the reasons it had then, ways to its home and work on the map, and the player's own actions with what each costs; skills, beliefs, neighbours, stores and history are folded. All families goes back to the same search, order, filter and place in the list. The selection is the household's id, so it holds when the list reorders or days pass
- **Families, in a large town** (2026-12-29, from 13 named families or the first quarter; `docs/CITY_QUARTERS.md`): the same page by groups. **Needs you:** families thinking of leaving, without shelter, hungry today or waiting for an answer, five shown and the rest folded; a town-wide shortage is said once. **Houses of influence:** each house that leads in beliefs, trade or arms as a card with three bars, which way each has gone in a year and why; the others one line each. **Who lives here:** six tables of bars, folded, each title giving its chief figure. **Families of the old town:** search and filters as before, then one line a family, folded by work. Searching, filtering or another order brings the list back. **The quarters:** one line each, opening on what its people do, how well, where they come from and who speaks for them. A family's own page says which house it is of.
- **Planning:** **Designate** (residential land while families lead: mark, prefer, clear; home plots, work ground while families lead, clear woods, till land); while families lead, **Shared works** (road, storehouse, watch post, with cost, shortcut, and a dot when the stores can supply it now or a triangle when it waits for materials) and, folded away, **Commission a building (optional)** (every other building, by category: placing a family's building directly, for when one is wanted just there); under the classic rules **Commission**, the whole catalog; **Encourage** (a pointer to Community), **Underway** (every site, who asked, who pays), and the keyboard shortcuts.
- **Planning, with commissions on (C2a, `TownCommissions`; `-- --commissions` or the meta `c2_commissions`):** first on the page, **Commission a common work**: the storehouse with its cost (materials under the chosen material, family-days, days for a full crew) and a button per area ("Among the homes (12)", the count being its clear sites today); pointing at a button lights the area and its clear sites on the map (the lens panel reads "Commission area lens"), clicking commissions it. At most two are open; commissions waiting to be sited are listed under it with **Withdraw it**, and one being built shows its one card in **Underway** (who commissioned it and when, the area, who sited it, where and why, the cost, then the stage). The council card adds **Commission a common work** (to the Planning page) and two lines (food under a roof; what is commissioned). The Overview's notices show a commission waiting for clear ground, and one finished in the last 30 days with its helpers and days. C2b: a card for each work the town can commission (storehouse, watch post, the well under `urb1_water`, the meeting hall under policies). **Shared works** keeps only the road row; the storehouse, watch post, well and hall rows and the optional **Commission a building** expander are gone, and the keys T and O (and a map click with those tools) do nothing (the meta `c2_direct_placement` brings them back). The council's lines add the readings that argue for each commons (families walking far for water, raids, rules waiting for a meeting hall). A family may bring a petition, "Household 3 asks for a well near its home", answered **Commission it** (the area is near that family's home) or **Not now**.
- **Overview, in every town with a map:** after the settlement summary, **How families live** (`HomeLadder`): homes on each rung, then up to four needs homes lack, slipping homes first, each with what answers it and a button to plan that building. Each family's card on **Families** says its rung and what it lacks; gold pips on each home on the map show its rung (amber while it slips).
- **Community:** **Guiding wisdom** (the leader's title and slots; each wisdom held with its meaning, how many families support it or have reservations, what families did about it, and the qualities and counter-qualities appearing; how each family takes it, with reasons; the wisdoms still to choose, which stay once chosen; docs/GUIDING_WISDOM.md), **Community priority** (one of no priority, food security, permanent housing, productive investment, cooperation, with what it asks; how many times the community changed its mind lately; the warnings for it under the current stores rule; how the town takes it: backing, who supports, does not mind or opposes, and the decisions it has tipped; each family's stance with its reasons; how the town would take each of the others; asks left from a town saved under the four work asks), **Shared resources** (the stores rule as two choices, what is always kept back, how often it held a family back), **Customs forming** (each expectation as families keep to it, and the wisdom that asks it; read-only), **Recognition and incentives** (reward helping; honour the selected family in four kinds), **The gathering** (respected voices, trust, how often the community changed its mind). Where petitions are on, a collapsed **Policies** line sits under the page's first sentence; its first card is the **Standing policies** switch (On / Off, the town's saved choice, off by default; `set_policies`), and while policies are off it is the only thing there ("Policies (off)"). With policies on, the line reads ("Policies (2 active, 1 to review)"): settings the player comes back to, not something always on screen. Opened, it holds a heed reading (families' mean receptiveness to the community's asks, and the share of their values the founders held), rules up for review first, then rows by tier: each Hamlet rule (newcomers, homes for settlers, relief) as a card with its rule in one line, its state (active, not set, suspended, paused for want of the gathering or a compact, locked) and last season's tally (yes, no, passed to you, misfires), and under it a **Change the rule** expander (fewer or more days, suspend or resume, remove, keep it when under review, the last two seasons' answers with the reading then and now); Village by-laws and Town offices as locked cards saying what they will hold and what unlocks them. Once the Village tier unlocks (POL1b), its by-laws are rows under their own heading (backing work, callings), after a line saying whether the town has the meeting hall that keeps them; a Hamlet rule using a by-law's settings is tagged "by-law"; and a rule's expander adds, from Village, steppers for each condition, adding or dropping readings (up to three), the newcomer quota or relief budget, and **Else ask me** or **Else turn them away** (the kind's other answer). The Planning page's shared works offer the meeting hall only with policies on. The council card adds one line ("Policies: 3 active, 1 to review", and a tier's unlock once, and each rule paused for want of its institution) and a **Review policies** button only when a rule is up for review; it, a passed-up petition's **Open the rule**, and a misfire notice's **Open this rule** all send `show_policies`, which opens the section at those rules. A rule's answers and misfires show on the Overview as notices just below Needs attention, not in it: they never pause and aren't decisions. A town under the retired builder rules has no Community page (owner, 2026-11-16, `docs/archive/BUILDER_DIRECTION.md`); `TownSidebar.get_tabs` leaves it out unless families lead.

## Signs Before Words

Owner, 2027-01-01: "less is more, we should look where we can reduce text and use other means for highlighing important information." For any screen, in this order:

1. Can a bar, a number, an icon, a colour or a light on the map say it? Then no sentence.
2. At rest, one short line at most. The reasons wait for a click or the pointer.
3. One thing stands out at a time. Six marked buttons mark nothing.
4. Each fact stands in one place on the screen.

Done so far: the Build strip, the first year's list, the stage card, every decision card (one sentence open, and a tag for the days a family will wait), the founder's words, *What came of it*. Still wordy: see Remaining Work.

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
- `decision_cards.gd` (`SidebarDecisions`): **one decision at a glance.** A card shows its first sentence and its answers, and each answer carries what follows from it (a button's `detail`, or a line that starts with the button's own words). The rest opens under "Why, and what follows". The three most pressing matters stand open, plus anything at priority 95 or above; the others wait behind one line. Cards with no answer are "Word about town". The number on the tab counts only matters that want an answer and have a priority of 50 or more. Pausing and the tests still read the whole list from `get_attention`.

**Who decides** (`SidebarPurpose`): Families, Planning, Community and Trade open with one sentence on what the page is for and, through the first year, what is the player's to decide and what is the families'. A new page needs a line there.

**The evening before** (`FirstEvening` for the words, `EveningWindow` for the drawing): the tutorial, four scenes over the town before a player's first morning. (1) Send a founder to work, and be refused for that founder's own reason. (2) Say what comes first, and see each founder's view of it. (3) A cold January: ask for the families' wood, buy it or take it, and see who gives, hides and resents. (4) What the player decides, and on which page, beside what families do without them. Every answer comes from the town's own rules (`CultureEffects`, `CommunityPriority`, `CommonCall`), and nothing in it changes the town; `tests/first_evening_validation.gd` holds both. It opens by itself once per player (`App`, setting `evening_seen`), can be left with Esc, and is replayed from the menu ("How this game is played") or the first card on the Overview. Changing a rule it speaks of means reading its words again.

**Pages open as the town grows** (`GrowingMenus`; owner, 2026-12-30: "keep it simple from the start and unlock menu items as the town levels or grows"). A new player's first town starts with two pages, Overview and Families. The rest opens one part at a time, at least 12 days apart, when the town reaches a size, when its matter comes up, or by a set day at the latest:

| Opens | When | By day |
|---|---|---|
| Planning: land for homes, fields, clearing | the second week, or a family finds no site | 12 |
| The charter | the second month | 30 |
| Community: what comes first, asks | hamlet | 90 |
| Common works, the woods' rule, more marks | hamlet | 105 |
| What families give and take | the summer council | 90 |
| Trade: offers, wagons, other towns | the first trader or offer, or village | 150 |
| Guiding wisdom | village | 180 |
| Watch and militia | a band on the road, or village | 360 |
| How the town lives, customs, how hard families work, every status row | village | 360 |
| Standing answers; regard and leadership; orders and masters; halls and workshops; coin | village | 390 to 510 |

- **Only the panel waits.** Every system runs from the first day, and the town lives the same with or without it (tested). Hunger, danger and families' own asks always show, and a button that leads to a closed part opens it. Until *How the town lives* opens, ideas below the pressing mark (50) stay off Needs attention, and the settlement's rows show only what is going badly.
- **The player is told:** a "new" card and a pointer under the tab say what just has, and *What opens as the town grows*, at the foot of the Overview, lists the rest with **Open everything now**.
- **Who has it:** a player's first town in a new world. Later towns and older saved games have every page (`City.menus` is empty).
- **A new section** on a page needs a line in `GrowingMenus.HEADINGS`, or it shows from the first day.

**The guided first year** (`FirstYearGuide`): eleven steps in a founder's voice, from the first morning's one question (food first, or homes first?) to the year's end, with the town's own figures. A step about a page waits until that page has opened. A small green pointer under a tab shows where a step leads. A step whose season has passed is let go, and so is one left standing for 20 days, and "I know my way, thank you" ends it for good. It never pauses the game.

**The first year's list** (`SidebarFirstYear`, `first_spring.gd`): promises, food, homes and winter, nearest first, from the first morning to the year's end; what it lists isn't repeated under Needs attention. **The charter** opens on its own sheet (`scripts/ui/charter_window.gd`). **Faces** (`FamilyFaces`) come from a family's name, age and number, and nothing is saved.

**The Build strip** (`BuildStrip`, under the map; only where the player plans the town, `docs/BUILD_THE_TOWN.md`): a short row of what can be staked, each with a bar for how far that need is met and a red number for how many more would meet it, the one most needed outlined (`BuildAdvice`; the reasons show when the pointer rests on a button). Above it stands one line: what is most needed, or the kind in hand with its cost beside the store's, or whose path is pointed at, its ways lit on the map (`WhoWalks`), or one asking family at a time, with *Here is fine*. That family's spot is lit on the map and the others' outlined. Pointing at a stake says who means to take it, or why no one will. It never pauses the game. **A quarrel over ground** is a card under Needs attention, and its ground is red on the map.

**Every press is answered** (`SidebarAnswerNote`): what it did, in green at the foot of the panel, until the next press or ten days pass. The first stranger to play pressed "Ask families for wool", saw the button go and never knew whether anyone had been asked. A new action that needs more than "You chose ..." gets its own sentence there.

**The town's course** opens the Community page: what comes first, what families give (each good with its own - and +), what they may draw, and the town's wisdom. The rest of the page is what follows from those four.

**Before founding** (`FirstSites`): the regional map flags three surveyed places near the view, by the water, on good soil, and with timber and stone, and says what each would feed and burn. None is deadly or short of firewood. No day passes until there is a town.

**Dates** are the calendar's, as in the top bar (`SettlementStage.get_date`), never days since the founding.

Pages are rebuilt when the day changes, after a click, and otherwise twice a second, not every frame (a family's outlook prediction is a full desire evaluation).

**Growing with the settlement:** a new page is a script with `build` and a line in `TownSidebar.TABS`. Later stages are expected to add pages (districts, institutions, regional view) and to aggregate the Families page (by lineage, House, or district) once a town has more families than a list reads well; the components need no change for either.

## Decisions And Judgment Calls (open to veto)

- **L opens the Families page** (and back) instead of the roster overlay over the map; **Tab / Shift+Tab** change pages. Every other key is unchanged; `tests/town_sidebar_validation.gd` presses each shortcut the Planning page lists.
- **Z shows the map's lenses** (sprint GEO1a): soil, water, woods, stone & clay, pasture, then the plain map; Esc also returns to it. It is listed under the Planning page's shortcuts (`SidebarPlanningPage.LENS_KEY`); being no tool, it is pressed by `tests/town_lenses_validation.gd`, not the sidebar's shortcut test. The lens's legend and summary sit in a panel at the map's lower left (`docs/TOWN_MAP.md`, Lenses).
- **The card beside a building on the map** (`MapCard`, 2026-12-28) says whose it is, what goes on there and what holds it back, and offers only what is the community's: a better building, a fence, its upkeep. Nothing on it sends or removes a worker. Towns not led by families keep the older card. A house's selection opens its family in the sidebar.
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

- **A history of decisions.** Each family keeps only its latest initiative note and social note; a log would let the Families page show how its choices changed. Proposed, not built: `docs/MENU_REVIEW.md`.
- **Who answered an appeal.** The priority counts the decisions it tipped by kind (improvements, help, long days) and a family remembers its first sacrifice in a while, but a family's choice of work is not counted as swayed, and norms keep only acceptance; results are mostly aggregate.
- **Current intention outside the influence model.** Under the classic rules families record no decisions, and families' wants are limited to the three ambitions.
- **Town events.** Beyond the chronicle's firsts and recent completions, there is no event log (arrivals, departures by name, quarrels settled), so Current activity draws on notes and notices.
- **A food forecast.** Days of food is today's stock over today's consumption; the season's harvest to come is not projected.

## Remaining Work

- **Fewer words** (Signs Before Words): the status rows after the first year, the small print under cards on the Community and Trade pages, and a family's own page.

1. Owner playtest of the layout and wording, especially Needs attention's choices and the Families page's length.
2. Hover tooltips inside the sidebar (status rows explaining their figures without opening Stores and figures).
3. A statistics view with history (resource trends over seasons) for Level 3.
4. Selected workplaces and sites in the sidebar beside the map card, so the card can shrink further.
5. ~~Grouping on the Families page for large towns~~ Built 2026-12-29.
6. Interface scale for small or very large windows, and keyboard navigation inside the sidebar.
