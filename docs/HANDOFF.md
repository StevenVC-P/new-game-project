# Handoff

What is true right now. The plan and the finish line: **`docs/DEFINITION_OF_DONE.md`**. Everything before it: `docs/archive/HANDOFF_2026-12-26.md`.

*Updated 2026-12-28.*

## Start here

- **The menu review is built** (2026-12-28, `feature/menu-review`): a Families page to read one home at a time, pages that say who decides what, plain map cards without worker buttons, and **the evening before**, a four-scene tutorial played with the founders. Screens, findings and pictures: `docs/MENU_REVIEW.md`. **Waiting for the owner:** play the evening and the first days (a new world opens on it once; afterwards the pause menu has it), and the four decisions at the end of that document.
- **The owner's first playtest notes are built** (2026-12-28, merged into `develop` from `feature/opening-redesign`): one look for every panel, the atlas, the site chooser, the founding windows, the first morning, the charter's own sheet, and the sound's "dink" and seam. Design, answers and departures from the mockups: `docs/OPENING_PLAYTEST.md`. **Waiting for the owner:** play the opening again, and hear the season tunes in play. The tunes are new (2026-12-28): the owner found the AI model's whistly and painful, and recorded harp, cello and violas "much better", if a bit slow, so all four seasons are now played that way and faster (`scripts/dev/play_tunes.py`). To read their game: the `playtest-analyst` agent on a copy of `%APPDATA%/Hearthlines/saves/autosave.save`.
- **New worlds and a new atlas** (2026-12-28, `feature/world-atlas`): taller planets shaped by plates, rain and rivers, drawn as an engraved, hand-coloured map; a side panel of numbered places pinned to it. Older saves keep their old planets. Design, figures and what geography could do next: `docs/WORLD_MAP.md`, "The Second Generation". **Waiting for the owner:** look at it, and send the brief's reference pictures, which never arrived. **Open:** the long balance measures (`M1_BALANCE.md`) were made on the old planets and haven't been repeated.
- Work is on **`feature/v1`**, in the worktree `ngg-v1` beside the main folder, and all of it is merged into `develop`. Claude Code sessions merge when every test passes, and push both; `main` is the owner's.
- **M0** is built, bar the last dead switches (line 1). Every town founded in the game has the whole world on; the game is called Hearthlines (a working title).
- **M1, a town worth leading:** built. The balance is in `docs/M1_BALANCE.md`; section 14 is the newest. On 24 used worlds of ordinary land, eight years: careful 354 people, careless 303, a grasping ruler 48, a town left alone 104. Left: the last check of line 3, ten years on worlds 101 to 160 (untouched), with the marks in section 14. Every town now has wells, hearths warmed in part and the tools outlook (b1fe8ab); wells do nothing measurable to growth, and neither do the ways that help (section 14).
- **M2, the first hour:** built. Blind plays (line 2) have begun: a fresh agent plays by pictures, mouse and keys (`tests/visual/remote_play.gd`, `scripts/dev/play.py`), and what confuses it gets fixed before the next. Four of five must reach year 2; three of three have. From what the third found dull or unexplained, the season's council says who wants what and why (`CouncilVoices`), and an ask no one answered says why families kept to other work (`FocusedAppeal.get_why_held_back`). Nobody has listened to the sound.
- **M3, quarters:** built (`docs/CITY_QUARTERS.md`). A town past 24 families whose couples find no home may open a side; from there it can grow to a great city, drawn on the map. Families of note rise out of the quarters by name (`QuarterHouses`).
- **M4, cities:** laws, fire, fever, great works, inheritance and debts between families are in the game (`docs/LAWS.md`). Keepers and scripted players make laws by what they believe, and a burnt quarter shows on the map. Quarters grow in real play since d41a622: before that a first quarter starved beside its own town, because it couldn't trade with it. A market town asks who may sell in it (`TownStalls`), a city who has a say in it (`CitySay`), and a great city where its bread comes from (`CityBread`).
- **M5, a living world:** built (`docs/LIVING_WORLD.md`). Other towns have peoples, rulers, harvests, trade and hunger; newcomers leave real places; houses marry; settled land gets towns; a town can be taken in hand and let go again. Line 8's hundred-year check holds on four marks of five; trade between other towns is too small.
- **M6, the long climb:** built, not proven. The realm's story has its own page (`RealmTelling`), the clock a 30x speed, the realm its mint, governors, far foundings (`SettlingLand`) and what holds its towns together (`RealmTies`, `docs/REALM.md`). Cities draw only the people the roads hold (`WorldTowns.get_answered`). The one long climb, on rules since replaced, reached 407,000 people at year 60.
- **What a town lives by now shapes what its families believe** (`LivedBy`), beliefs learned in life count everywhere, and two great families can fall out (`GreatQuarrels`): `docs/CULTURE_AND_VALUES_MODEL.md`. Built after a measure showed views left no mark on belief. **On trial, on in every game:** these two, `word_home` and `pol1f_cohesion`. On six used worlds the two new ones cost 10% of people, which is the limit.
- **M7, release:** begun. Settings, crash records, credits, a saved game kept for each version (`tests/old_saves`, never replace one) and a draft store page (`release/`) are in. Each people to lead and each size of town has a painted scene (`ScenePictures`, `assets/scenes/RECIPES.md`), made with the PC's own picture model (the `make-asset` skill). Most sounds are made with the PC's own sound model (`scripts/dev/record_sounds.py`; the owner leaves the choice to Claude, 2026-12-27). Before the game is sold, the owner has to register for Stability AI's community licence.
- **Older saves:** a save whose second town was founded after its first year may show different borders on the regional map, because a nation's age is now counted from the day its town was founded.
- **Line 9, smoothness:** the day is lived in parts a few milliseconds long, towns side by side on worker threads (`docs/ARCHITECTURE.md`). In the Windows build a realm of 45 towns lives 79 of 100 days at 10x (51 before 2026-12-28), a middle day taking 97 ms and a month's end 1.5 s: **not met**. An ordinary town keeps up at every speed. Measure with `Hearthlines.exe -- --self-check=<folder> --speed-from=<save>`, which also names the steps too long for a frame, with nothing else running.
- A bare `City.new()` still has none of the whole world, so the pinned reference towns hold. A test that founds through `main.gd` gets the whole game unless it sets `main.whole_world = false`.

## Owner's notes for the next session

- **A town's industry should be shiftable too** (owner, 2026-12-28; a note, nothing built or designed yet). In their words: "not entirely, you cant expect a lumber mill town where its all rocks, but think like dwarf fortress, where the exports of the town are from the talents and wants of the dwarves". So the land sets what is possible, and the families' skills and wishes decide which of it the town becomes known for and sells. The same site led differently, or settled by other families, should be able to end with different exports. This refines "towns live off their land" (2026-12-25), which stays true for what the land can't give. To look at first: how far exports on one site differ today between games, and what `TownMasters`, `CraftWays` and `WayOfLife` already do towards it.

## Next, unless the owner says otherwise

1. **The ten-view measure, on unused worlds 388 to 397:** `python scripts/dev/ten_views.py --trial` in a worktree nobody edits, about eight hours with four games at a time. It decides the four rules on trial (no worse than 10% fewer people; feuds in a quarter to six in ten games; one that measures as nothing is deleted) and lines 4 and 13. It was stopped after 14 games on 2026-12-28 so that the owner could play. In world 388 the commune's town died at year 8 and strong office's fell to 7 people, out of wood and tools after three years of bad weather, where the other views had 370 to 820: see whether the game had shown them why.
2. **Line 3's last check:** ten years, worlds 101 to 160, four players, marks in `docs/M1_BALANCE.md`, section 14. About seven hours.
3. **The nine long campaigns** of line 6, on worlds 379 to 387, by three roads; they need more than 60 years. The clean timing of line 9 with them.
4. **Two more blind plays** (line 2 needs four of five; three of three so far). A fourth was begun and stopped without a move: the game draws no pictures while its window is minimised.
5. **Release** (lines 10 to 12): pictures at 4K, store screenshots, measured requirements, a clean-folder install, ten campaigns without script errors.

## Decisions that stand (don't reopen without the owner)

- The five fixed points in `DEFINITION_OF_DONE.md`.
- No price caps or floors in barter; families plan needs 1 to 12 months ahead by their values.
- Token budget: writing 70%, planning 20%, testing 10% (`.claude/rules/tokens.md`). Balance claims need a matched measure on sites not used for tuning, its marks written first.
- Agents (owner, 2026-12-26): only for blind plays and for checking saves on risky merges.

## Risks and gotchas

- Still to do with a window: `tests/benchmarks/great_city_bench.gd` (never run).
- `pow()` and `exp()` round differently on the main thread than on a worker: anything a town works out in its day must run through `DayRunner.run_abreast`, or a saved game may drift from one played on.
- D: is a spinning disk: run `scripts/dev/fast_logs.ps1` in a new worktree, and import once.
- Relative paths land in the main folder. Use absolute ones.
- `tests/world_map_flow_validation.gd` is flaky (wheel-zoom drift); the gate reruns it once.
- Luck alone moves a town's people at year 8 by about 30. `--meta=reroll` in `divergence_check.gd` measures it.
- Older worktrees: `ngg-auth-runs`, `ngg-authority`, `ngg-market`, `ngg-merge`, `ngg-s-pol1f`, `ngg-s-woodm` and `ngg-sprint` hold uncommitted files. Leave them.
