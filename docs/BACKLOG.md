# Backlog

Every known fault, gap, missing measure and unbuilt idea, in one place. **A long session takes its work from here.** Where the project stands and what waits for the owner's play: `docs/HANDOFF.md`. The large pieces, FW1 to FW8: `docs/MASTER_ROADMAP.md`.

## How to use it

- **Taking work:** go down the page: Faults, then Gaps, then Measures. The top `open` row comes first unless the owner named something else. Ideas wait until Faults and Gaps are empty, or until the roadmap reaches them (owner, 2027-01-01: "those gaps and faults first").
- **Before starting a row,** check nobody else has it: its status here, and `git worktree list` for a branch of that name. Then check it still happens; some rows are older than the rules they describe. Name your branch after the row (`fix/f3-lodges`) and set its status to `in work: <branch>`.
- **Found something you aren't fixing now?** Add a row in the same commit as the work that showed it: what happens, where it was seen, and the file or test to start from. Don't leave it only in a report, a design doc or the conversation.
- **Finished:** delete the row in the commit that finishes it. Git and the system's own doc keep the story. If it turned out not to be a fault, say so in that doc.
- **Numbers are never used again.** Take the next one in its letter: F7, G12, M11, I14, O3. Change this line when you do.
- **Statuses:** `open`; `in work: <branch>`; `built: <branch>`, which waits for its merge; `waits: <for what>`.

`scripts/dev/status.ps1` prints the counts and the first open rows at every session start, and `scripts/dev/check_docs.py` checks the rows' form.

## Faults: the game does something wrong

| Id | Status | What happens | Where to start |
|---|---|---|---|
| F1 | in work: fix/no-toolmaker | **A new family can take a departed one's number,** so petitions, trust and memories kept by number may be read as its own. It hid four newcomers who were turned away | `City.get_next_household_id`; `tests/founded_town_regression.gd`. The pinned towns may move |
| F2 | built: feature/city-streets | **Five faults from the look at a7caf08:** the charter cuts off names, two founders share a face, a family's page contradicts itself on beliefs, `realm_capture.gd` doesn't load, and figures leap under the player (wood needed went from 482 to 2,833) | That branch's `docs/HANDOFF.md` says what was done for each |
| F3 | open | **Lodges in the same woods each count the whole woods,** so each family expects more game than two can have | `docs/AUTONOMOUS_OCCUPATIONS.md`, known limitation 5 |
| F4 | open | **Every founding at fertile valley, start 11, starved in its first year.** Never traced. Seen in December, before the food and founding rules changed | `docs/FIRST_YEAR.md`, Still open. First see if it still happens |
| F5 | open | **The suggested first countries don't count jungle as woodland,** so hot countries score too low. Mending it changes which places a new player is offered | `scripts/world/first_country.gd`, line 64; `far_land.gd` has the full list of woods |
| F6 | open | **`tests/world_map_flow_validation.gd` is flaky** (the wheel zoom drifts). The gate runs it again once, which could hide a real failure | The test, and `scripts/run_tests.ps1` |

## Gaps: it works, but not well enough for 1.0

| Id | Status | What is missing | Where to start |
|---|---|---|---|
| G1 | built: feature/city-streets | **Lighter years 2 to 10, a city that looks like one, and the realm's story as a book.** None of the three has been played | That branch's `docs/HANDOFF.md`, `docs/CITY_QUARTERS.md` |
| G2 | in work: fix/no-toolmaker | **Towns with no toolmaker.** Two of the weakest towns in the night's runs of 30 December ran out of tools, one under each way of planning | `docs/TOOLS_LINE_BRIEF.md`, `docs/MARKET_MODEL.md` |
| G3 | open | **A realm of 45 towns can't keep up at 10x** (definition of done, line 9): it lives 79 of 100 days, and a month's end takes 1.5 s | `Hearthlines.exe -- --self-check=<folder> --speed-from=<save>`, nothing else running |
| G4 | waits: F2, G1 and G2 merged | **A new Windows build.** The newest is from 2026-12-28, and it is the one the owner plays | `docs/TESTING.md`, `release/` |
| G5 | open | **A great city is slow to look at:** one street of a million-person city takes 26 ms a frame, and opening the city takes 18.6 s. Measured before the city was redrawn (G1) | `tests/benchmarks/great_city_bench.gd`, which has never been run and needs a window |
| G6 | open | **The worst day of a town's second year took 137 ms,** when a day at 10x has 200 ms for everything | `docs/M1_BALANCE.md`; time it again first |
| G7 | open | **A city's quarters send no one to the militia or the watch.** Both still come only from the old town | `docs/CITY_QUARTERS.md`, Who would fight; `scripts/domain/town_defense.gd` |
| G8 | open | **The question cards:** work refused twice is proposed again (fix 5), the woods take three cards (fix 6), asking is free and often does nothing, in a founding camp above all (half of fix 7), and newer choices never come back to the player (fix 8) | `docs/DECISION_CARDS.md`, What to change; `docs/FIRST_YEAR.md` |
| G9 | open | **Coin in free towns:** it gathers in the community's chest, striking it takes none of the smith's time, and there are no merchants' loans | `docs/COINS_AND_NATIONS.md` |
| G10 | open | **Too little trade between other towns** (line 8): 4 to 5% of towns, after three changes to the model. The reason is known: most people live in cities that must feed themselves. It needs the world laid out anew, or a different mark | `docs/LIVING_WORLD.md` |
| G11 | open | **The third founder of an age borrows a face from the next,** since there are only ten engravings. Twelve more are described and wait for 13 GB of free memory on this PC | `assets/ui/RECIPES.md` on `feature/city-streets` |

## Measures: nobody knows yet

Write the marks first, and use worlds not used for tuning (the next fresh ones start at 536). One long measure at a time: the machine runs four games at once.

| Id | Status | The question | How |
|---|---|---|---|
| M1 | open | **Earthquakes and building materials.** That a hardwood frame stands best and earth worst is judgment; no quake struck a town in any run | `docs/LOCAL_MATERIALS.md`, `docs/PERILS.md` |
| M2 | open | **What black soil does to a town's growth,** on the third generation of worlds | `docs/WORLD_MAP.md`, The Third Generation |
| M3 | open | **Do led towns still do better?** The milestone 1 measures were made on the old planets | `docs/M1_BALANCE.md`, section 14 |
| M4 | open | **Two more blind plays** of the opening (line 2 needs four of five to reach year 2; three of three have) | The game draws nothing while its window is minimised |
| M5 | open | **Integrated graphics:** never tried | `docs/TOWN_MAP.md` |
| M6 | waits: FW8 | **The ten views:** is one game unlike another (lines 4 and 13)? It also decides the four rules on trial (`LivedBy`, `GreatQuarrels`, `word_home`, `pol1f_cohesion`): no worse than 10% fewer people, feuds in a quarter to six in ten games, and one that measures as nothing is deleted. About eight hours | `python scripts/dev/ten_views.py --trial`, worlds 421 to 430, in a worktree nobody edits. Stopped after 14 games on 2026-12-28. In world 388 the commune's town died at year 8 and strong office's fell to 7 people, out of wood and tools, where other views had 370 to 820: had the game shown them why? |
| M7 | waits: FW8 | **Line 3's last check:** ten years, worlds 101 to 160, four players. About seven hours | `docs/M1_BALANCE.md`, section 14 |
| M8 | waits: FW8 | **Nine long campaigns** by three roads, for line 6, with the clean timing of line 9 | Worlds 379 to 387 |
| M9 | waits: FW8 | **The great city** (line 14): 159,000 people at most in a judged campaign, on old rules; the mark is a million | `docs/REALM.md`, `docs/DEFINITION_OF_DONE.md` |
| M10 | waits: FW8 | **Release** (lines 10 to 12): pictures at 4K, store screenshots, measured requirements, a clean-folder install, ten campaigns without script errors | `docs/DEFINITION_OF_DONE.md` |

## Ideas: wanted, not promised

| Id | Status | The idea | Where it is written |
|---|---|---|---|
| I1 | waits: FW4 | **Trade in kinds of wood and stone:** a town of pine buys oak, or sells its granite as granite | `docs/LOCAL_MATERIALS.md`, Not built |
| I2 | open | Hardwood as better firewood; walls of two materials, stone below and timber above | `docs/LOCAL_MATERIALS.md`, Not built |
| I3 | waits: FW4 | A family's page keeps its last eight decisions | `docs/MENU_REVIEW.md` |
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

## Only the owner can

What to play and look for is in `docs/HANDOFF.md`, Waiting for the owner.

| Id | Status | What | Why it matters |
|---|---|---|---|
| O1 | open | **Listen to the game:** the tunes, the countryside and the ten effects | Tests show that they load, loop and don't clip, not that they are pleasant (line 10) |
| O2 | open | **Say which old worktrees may go.** There are about 48, most of them merged | Seven hold uncommitted files (`docs/HANDOFF.md`, Risks and gotchas), so none is removed without a word |
