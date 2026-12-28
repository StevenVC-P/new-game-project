# Handoff

What is true right now. The plan and the finish line: **`docs/DEFINITION_OF_DONE.md`**. Everything before it: `docs/archive/HANDOFF_2026-12-26.md`.

*Updated 2026-12-28.*

## Start here

- Work is on **`feature/v1`**, in the worktree `ngg-v1` beside the main folder. Claude Code sessions merge it into `develop` when every test passes, and push both; `main` is the owner's.
- **M0** is built, bar the last dead switches (line 1). Every town founded in the game has the whole world on; the game is called Hearthlines (a working title).
- **M1, a town worth leading:** built. The balance is in `docs/M1_BALANCE.md`; section 14 is the newest. On 24 used worlds of ordinary land, eight years: careful 354 people, careless 303, a grasping ruler 48, a town left alone 104. Left: the last check of line 3, ten years on worlds 101 to 160 (untouched), with the marks in section 14. Every town now has wells, hearths warmed in part and the tools outlook (b1fe8ab); wells do nothing measurable to growth, and neither do the ways that help (section 14).
- **M2, the first hour:** built. Blind plays (line 2) have begun: a fresh agent plays by pictures, mouse and keys (`tests/visual/remote_play.gd`, `scripts/dev/play.py`), and what confuses it gets fixed before the next. Four of five must reach year 2; three of three have. From what the third found dull or unexplained, the season's council says who wants what and why (`CouncilVoices`), and an ask no one answered says why families kept to other work (`FocusedAppeal.get_why_held_back`). Nobody has listened to the sound.
- **M3, quarters:** built (`docs/CITY_QUARTERS.md`). A town past 24 families whose couples find no home may open a side; from there it can grow to a great city, drawn on the map. Families of note rise out of the quarters by name (`QuarterHouses`).
- **M4, cities:** laws, fire, fever, great works, inheritance and debts between families are in the game (`docs/LAWS.md`). Keepers and scripted players make laws by what they believe, and a burnt quarter shows on the map. Quarters grow in real play since d41a622: before that a first quarter starved beside its own town, because it couldn't trade with it. A market town asks who may sell in it (`TownStalls`), a city who has a say in it (`CitySay`), and a great city where its bread comes from (`CityBread`).
- **M5, a living world:** built (`docs/LIVING_WORLD.md`). Other towns have peoples, rulers, harvests, trade and hunger; newcomers leave real places; houses marry; settled land gets towns; a town can be taken in hand and let go again. Line 8's hundred-year check holds on four marks of five; trade between other towns is too small.
- **M6, the long climb:** begun. The realm's story is told on its own page (`RealmTelling`), the clock has a 30x speed, and the realm has its mint and governors. A realm no longer stops founding towns when its first country is full: settlers go on to far land (`SettlingLand`), and most of them come out of the quarters. Cities now draw only the people the roads of the world hold (`WorldTowns.get_answered`), so half a million in one city comes around year 70 to 85, not 50. A great realm settles what holds its towns together (`RealmTies`, `docs/REALM.md`; its sizes are unmeasured). What each stage asks that the last didn't is tabled in `docs/LAWS.md`. Left: the long campaigns by three roads (nine 60-year jobs planned on worlds 379 to 387; they will need to be longer), and the mark for hours of play in line 6.
- **M7, release:** begun. Settings, crash records, credits, a saved game kept for each version (`tests/old_saves`, never replace one) and a draft store page (`release/`) are in. Each people to lead and each size of town has a painted scene (`ScenePictures`, `assets/scenes/RECIPES.md`), made with the PC's own picture model (the `make-asset` skill). The tunes and most sounds are made with the PC's own music and sound models (`scripts/dev/record_sounds.py`; the owner leaves the choice to Claude, 2026-12-27). Before the game is sold, the owner has to register for Stability AI's community licence.
- **Older saves:** a save whose second town was founded after its first year may show different borders on the regional map, because a nation's age is now counted from the day its town was founded.
- **Line 9, smoothness:** the day is lived in parts a few milliseconds long (`docs/ARCHITECTURE.md`, "The day runs in parts"). A day's cost grows with every family lived by name in every town, so a town left to its keeper keeps fewer of them the more towns there are (`TownQuarters.get_core_most`). In the Windows build a realm of 14 towns lived 133 of 150 days at 10x, with frames up to 148 ms: **not met**. Measure with `Hearthlines.exe -- --self-check=<folder> --speed-from=<save>`, which also names the steps too long for a frame; find what to make cheaper with `profile.ps1 tests/benchmarks/realm_profile.gd`.
- A bare `City.new()` still has none of the whole world, so the pinned reference towns hold. A test that founds through `main.gd` gets the whole game unless it sets `main.whole_world = false`.

## Decisions that stand (don't reopen without the owner)

- The five fixed points in `DEFINITION_OF_DONE.md`.
- No price caps or floors in barter; families plan needs 1 to 12 months ahead by their values.
- Token budget: writing 70%, planning 20%, testing 10% (`.claude/rules/tokens.md`). Balance claims need a matched measure on sites not used for tuning, its marks written first.
- Agents (owner, 2026-12-26): only for blind plays and for checking saves on risky merges.

## Risks and gotchas

- **The PC's graphics card was lost on 2026-12-27 at about 22:30** (`nvidia-smi`: "GPU is lost. Reboot the system"). Until the owner restarts the PC nothing that opens a window works: pictures, blind plays, frame timing, made art. Headless tests and runs are fine. Waiting on it: `tests/benchmarks/great_city_bench.gd` (never run), the crash on closing in `DEFINITION_OF_DONE.md`, pictures of the new Overview cards, the Windows build's day timing.
- D: is a spinning disk: run `scripts/dev/fast_logs.ps1` in a new worktree, and import once.
- Relative paths land in the main folder. Use absolute ones.
- `tests/world_map_flow_validation.gd` is flaky (wheel-zoom drift); the gate reruns it once.
- Luck alone moves a town's people at year 8 by about 30. `--meta=reroll` in `divergence_check.gd` measures it.
- Older worktrees: `ngg-auth-runs`, `ngg-authority`, `ngg-market`, `ngg-merge`, `ngg-s-pol1f`, `ngg-s-woodm` and `ngg-sprint` hold uncommitted files. Leave them.
