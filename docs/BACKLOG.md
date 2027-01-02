# Backlog

Every known fault, gap, missing measure and unbuilt idea, in one place. **A long session takes its work from here.** Where the project stands and what waits for the owner's play: `docs/HANDOFF.md`. The large pieces, FW1 to FW8: `docs/MASTER_ROADMAP.md`.

## How to use it

- **Taking work:** go down the page: Faults, then Gaps, then Measures. The top `open` row comes first unless the owner named something else. Ideas wait until Faults and Gaps are empty, or until the roadmap reaches them (owner, 2027-01-01: "those gaps and faults first").
- **Before starting a row,** check nobody else has it: its status here, and `git worktree list` for a branch of that name. Then check it still happens; some rows are older than the rules they describe. Name your branch after the row (`fix/f3-lodges`) and set its status to `in work: <branch>`.
- **Found something you aren't fixing now?** Add a row in the same commit as the work that showed it: what happens, where it was seen, and the file or test to start from. Don't leave it only in a report, a design doc or the conversation.
- **Finished:** delete the row in the commit that finishes it. Git and the system's own doc keep the story. If it turned out not to be a fault, say so in that doc.
- **Numbers are never used again.** Take the next one in its letter: F16, G26, M12, I16, O3. Change this line when you do.
- **Statuses:** `open`; `in work: <branch>`; `built: <branch>`, which waits for its merge; `waits: <for what>`.

`scripts/dev/status.ps1` prints the counts and the first open rows at every session start, and `scripts/dev/check_docs.py` checks the rows' form.

## Faults: the game does something wrong

| Id | Status | What happens | Where to start |
|---|---|---|---|
| F3 | open | **Lodges in the same woods each count the whole woods,** so each family expects more game than two can have | `docs/AUTONOMOUS_OCCUPATIONS.md`, known limitation 5 |
| F4 | open | **Every founding at fertile valley, start 11, starved in its first year.** Never traced. Seen in December, before the food and founding rules changed | `docs/FIRST_YEAR.md`, Still open. First see if it still happens |
| F5 | open | **The suggested first countries don't count jungle as woodland,** so hot countries score too low. Mending it changes which places a new player is offered | `scripts/world/first_country.gd`, line 64; `far_land.gd` has the full list of woods |
| F6 | open | **`tests/world_map_flow_validation.gd` is flaky** (the wheel zoom drifts). The gate runs it again once, which could hide a real failure | The test, and `scripts/run_tests.ps1` |
| F7 | open | **In winter, families plan for the winter after this one as well,** so the wood they want leaps on its first day. Only the page was mended | `FamilyInitiative.get_wood_need` |
| F8 | open | **The Overview and the Families page disagree on who has a house.** "2 families live in a tent or a hut" on one, "Every family has a house" on the other: the filter "No house" counts a hut as a house. Three blind players of five stumbled on it | `overview_page.gd`, `get_need_title`; `families_page.gd`, `describe_none` |
| F9 | open | **"People are warned off this town: no family would set out for it" can stand beside "A family would settle here, if there were a home".** The petition doesn't ask what the town's name is | `good_name.gd`, `get_warnings`; `town_petitions.gd`, the settler's petition |
| F10 | open | **Tools read "Running low" with 108 in store,** enough for 324 days: falling by a quarter of a tool a day is enough for the warning, however many there are | `City.get_tool_pressure` |
| F11 | open | **One thing is counted as many:** "1 workplaces stand empty", "1 carts", "1 ploughs", "1 production buildings unstaffed". Also "a orchard" | `overview_page.gd`, `get_work_status`; `city.gd`, the labor pressure; the trade page |
| F12 | open | **In a warm country the first winter's warning makes no sense:** "We will burn about 0 wood before spring", and then that cold families leave. Both fresh blind players, in warm countries | `first_year_guide.gd`, about line 224 |
| F14 | open | **A promise and the terms can contradict each other.** "What a family makes is its own" is kept while the town takes no more than 4 parts in 10, but what you build pays the town 60 to 75 in 100 and isn't judged by it | `town_charter.gd`, `light_hand`; `founder_builds.gd`, `get_rate_on` |
| F15 | open | **Small faults on the strip, the page and the bar, from blind session 6:** "1275 days le" cut off; "The first year" still a heading in year two; the food bar is green beside "lasts 5 days"; the top bar counts 559 food where the strip says the town has 406 of its own; a building's card stays open until Escape | `town_sidebar.gd`, `first_spring.gd`, `build_strip.gd` |
| F13 | open | **A home is offered that the town hasn't the wood for:** "Takes 6 of the town's 4 wood". It doesn't say that the home would wait for timber | `town_petitions.gd`, `BUILD_HOME`, about line 979 |

## Gaps: it works, but not well enough for 1.0

| Id | Status | What is missing | Where to start |
|---|---|---|---|
| G3 | open | **A realm of 45 towns can't keep up at 10x** (definition of done, line 9): it lives 79 of 100 days, and a month's end takes 1.5 s. Cheaper look-ups took under a tenth off; the next step is a day spread over several frames (`docs/HANDOFF.md`, B4) | `Hearthlines.exe -- --self-check=<folder> --speed-from=<save>`, nothing else running |
| G5 | open | **A great city is slow to look at:** one street of a million-person city takes 26 ms a frame, and opening the city takes 18.6 s. Measured before the city was redrawn (G1) | `tests/benchmarks/great_city_bench.gd`, which has never been run and needs a window |
| G6 | open | **The worst day of a town's second year took 137 ms,** when a day at 10x has 200 ms for everything | `docs/M1_BALANCE.md`; time it again first |
| G7 | open | **A city's quarters send no one to the militia or the watch.** Both still come only from the old town | `docs/CITY_QUARTERS.md`, Who would fight; `scripts/domain/town_defense.gd` |
| G8 | open | **The question cards:** work refused twice is proposed again (fix 5), the woods take three cards (fix 6), asking is free and often does nothing, in a founding camp above all (half of fix 7), and newer choices never come back to the player (fix 8) | `docs/DECISION_CARDS.md`, What to change; `docs/FIRST_YEAR.md` |
| G9 | open | **Coin in free towns:** it gathers in the community's chest, striking it takes none of the smith's time, and there are no merchants' loans | `docs/COINS_AND_NATIONS.md` |
| G10 | open | **Too little trade between other towns** (line 8): 4 to 5% of towns, after three changes to the model. The reason is known: most people live in cities that must feed themselves. It needs the world laid out anew, or a different mark | `docs/LIVING_WORLD.md` |
| G11 | open | **The third founder of an age borrows a face from the next,** since there are only ten engravings. Twelve more are described and wait for 13 GB of free memory on this PC | `assets/ui/RECIPES.md` |
| G12 | open | **Wood, tools and food eaten a day are far down a long Overview.** Four blind players of five said so, before the pages were cut on 2027-01-01: see first if it still holds. Tools took a blind player 3 looks, and they expected wood and tools in the bar at the top. Both called the page very long; its cards also change places | `town_status_bar.gd`, `overview_page.gd`. `feature/plan-it-clearly` is shortening these pages: look at it first |
| G13 | open | **Nothing says plainly that no robbers are coming, or that nobody is leaving.** The town's safety is one small line at the foot of the Overview. Asked about robbers, one blind player took 3 looks and the other gave up after 6. Whether a trader was in town, or a family leaving, was as hard to tell for three of the five | `overview_page.gd`, Around the town; `docs/PERILS.md` |
| G14 | open | **With every family housed, the bar says "0 empty homes" or "0 free",** which answers a different question. Whether anyone has no house took two blind players 4 looks each, one of them counted fairly. In a narrower window the bar's short forms ("47d", "6/7", "7 · 24") have to be guessed | `town_status_bar.gd`, `get_chips` |
| G15 | open | **The clock stops for a new decision without saying that is why.** A blind player saw only that it kept stopping on the first of a month | `main.gd`, `pause_for_new_decision` |
| G16 | open | **Figures that seem to disagree,** as three blind players read them; not traced. The food figure's tooltip says "surplus" while a red card says "too little food"; "Food in store" counts what families hold and "the common store" doesn't; food "lasts 47 days" and carries the town "about 259" (without and with what its work brings in); clothing "1 in store, 1 wanted" beside "6 homes lack clothing"; a hut that takes "6 of the town's 0 wood"; "Maud Stead keeps a woodcutter: no one cuts wood" | `first_spring.gd`, `get_stores`; `overview_page.gd`; `town_petitions.gd`; `family_initiative.gd` |
| G17 | open | **The Families page keeps its filter when the player comes back,** so the list looks empty | `town_sidebar.gd`, `roster` |
| G18 | open | **The card of a house picked on the map stays over the middle of the town** through other pages and months of play, until "All families" is pressed. One blind player; not traced | `city_building_overlay.gd`; `town_sidebar.gd`, `close_household` |
| G19 | open | **Three places still say in words what a sign could:** the status rows after the first year, the small print under cards on the Community and Trade pages, and a family's own page. Wait for the owner's word on the first cut, which may be too bare | `docs/TOWN_UI.md`, Signs Before Words |
| G20 | open | **A refused stake says only "Blocked terrain" or "Occupied tiles",** not what is in the way or where it could go. One blind player tried to fish on the water and cut wood inside the forest, and learned nothing from either | `building_placement.gd`, about lines 52 to 64; the strip under the map |
| G21 | open | **The start called "Easier: a river and neighbours" was claimed by two crowns, with robbers likely,** in both fresh blind plays. The score looks at water and nearness to neighbours, not at claims | `first_country.gd`, `score_gentle` |
| G22 | open | **A suggested site's food and its survey differ:** food for 328 people on the one, 208 from farms and 64 from fish on the other; 223 against 104 and 63 in the other game. Not traced further | `first_sites.gd`, about line 118 (`people_fed_near`); `site_survey.gd` |
| G24 | open | **"See the town's guard" opens the top of the Community page,** with Watch and Militia folded far below, and how a bandits' threat ended was never seen. One blind player | `perils.gd`, the band's card; `town_sidebar.gd`, `reveal` |
| G25 | waits: owner | **Where you build, year two asks nothing of you:** nobody goes hungry, and the store holds about 5,000 food for 90 people. Sending for families uses some of it; upkeep on empty workplaces was tried and did nothing. Wait for the owner's play of the branch | `docs/FAMILIES_IN_PLAY.md`, Measured; `docs/FOUNDER_BUILDS.md`, Results |

## Measures: nobody knows yet

Write the marks first, and use worlds not used for tuning (the next fresh ones start at 647). One long measure at a time: the machine runs four games at once.

| Id | Status | The question | How |
|---|---|---|---|
| M1 | open | **Earthquakes and building materials.** That a hardwood frame stands best and earth worst is judgment; no quake struck a town in any run | `docs/LOCAL_MATERIALS.md`, `docs/PERILS.md` |
| M2 | open | **What black soil does to a town's growth,** on the third generation of worlds | `docs/WORLD_MAP.md`, The Third Generation |
| M3 | open | **Do led towns still do better?** The milestone 1 measures were made on the old planets | `docs/M1_BALANCE.md`, section 14 |
| M5 | open | **Integrated graphics:** never tried | `docs/TOWN_MAP.md` |
| M6 | waits: FW8 | **The ten views:** is one game unlike another (lines 4 and 13)? It also decides the four rules on trial (`LivedBy`, `GreatQuarrels`, `word_home`, `pol1f_cohesion`): no worse than 10% fewer people, feuds in a quarter to six in ten games, and one that measures as nothing is deleted. About eight hours | `python scripts/dev/ten_views.py --trial`, worlds 421 to 430, in a worktree nobody edits. Stopped after 14 games on 2026-12-28. In world 388 the commune's town died at year 8 and strong office's fell to 7 people, out of wood and tools, where other views had 370 to 820: had the game shown them why? |
| M7 | waits: FW8 | **Line 3's last check:** ten years, worlds 101 to 160, four players. About seven hours | `docs/M1_BALANCE.md`, section 14 |
| M8 | waits: FW8 | **Nine long campaigns** by three roads, for line 6, with the clean timing of line 9 | Worlds 379 to 387 |
| M9 | waits: FW8 | **The great city** (line 14): 159,000 people at most in a judged campaign, on old rules; the mark is a million | `docs/REALM.md`, `docs/DEFINITION_OF_DONE.md` |
| M10 | waits: FW8 | **Release** (lines 10 to 12): pictures at 4K, store screenshots, measured requirements, a clean-folder install, ten campaigns without script errors | `docs/DEFINITION_OF_DONE.md` |
| M11 | waits: owner | **The families' new numbers:** how much trust a favour, an honour or a marked wood moves, how fast neighbours' ties move. Judgment, apart from the runs in the doc; credit for good neighbours was too small to show over a town | `docs/FAMILIES_IN_PLAY.md`; `economy_balance.gd`, `FAVOUR_`, `NEXT_DOOR_`, `MARKED_LAND_` |

## Ideas: wanted, not promised

| Id | Status | The idea | Where it is written |
|---|---|---|---|
| I1 | open | **Trade in kinds of wood and stone:** a town of pine buys oak, or sells its granite as granite | `docs/LOCAL_MATERIALS.md`, Not built |
| I2 | open | Hardwood as better firewood; walls of two materials, stone below and timber above | `docs/LOCAL_MATERIALS.md`, Not built |
| I4 | open | Families bring bargains of their own, and promise their side in a later quarrel | `docs/BARGAINS.md`, Not built |
| I5 | open | Banks; danger on the road; carts and drivers taken from the town's work; another nation's towns answering its policies | `docs/COINS_AND_NATIONS.md`, Not built yet |
| I6 | open | A master's way improved here, two masters at once, a rival town stronger for a master it won | `docs/MASTERS_AND_WAYS.md`, Not built |
| I7 | open | A family moves house; wells and meeting places that homes gather round | `docs/HOME_SITES.md`, Still Open |
| I8 | open | A town's own chapters, other towns' stones, buildings that keep the look of their age | `docs/MASTER_ROADMAP.md`, MO |
| I9 | open | Snow on roofs, and seasons on the regional and world maps | `docs/TOWN_MAP.md`, Remaining Work |
| I10 | open | The regional map draws the player's town from its real buildings; the town's own spur road shows on the town map | `docs/TOWN_MAP.md`, Remaining Work |
| I11 | open | A theme for the title screen, and the seal of the charter | `docs/OPENING_PLAYTEST.md` |
| I12 | open | Fouled water and sickness where wells stand near middens | `docs/sprint/BOARD.md`, URB1b |
| I13 | open | Fire in close timber towns, with stone, spacing, wells and the watch as answers. Walls now know what they are made of | `docs/sprint/BOARD.md`, URB1c |
| I15 | open | **More to do while waiting.** The blind player's longest stretches, autumn to spring of the first year, had "little to do" but speed up | `docs/SCREEN_QUESTIONS.md`, session 6 |
| I14 | waits: owner | **Wants from a family's own history:** to live beside kin, to marry into a house, to have an old slight put right | `docs/FAMILIES_IN_PLAY.md`, Not done |

## Only the owner can

What to play and look for is in `docs/HANDOFF.md`, Waiting for the owner.

| Id | Status | What | Why it matters |
|---|---|---|---|
| O1 | open | **Listen to the game:** the tunes, the countryside and the ten effects | Tests show that they load, loop and don't clip, not that they are pleasant (line 10) |
| O2 | open | **Say which old worktrees may go.** There are about 48, most of them merged | Seven hold uncommitted files (`docs/HANDOFF.md`, Risks and gotchas), so none is removed without a word |
