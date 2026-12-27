# Handoff

What is true right now. The plan and the finish line: **`docs/DEFINITION_OF_DONE.md`**. Everything before it: `docs/archive/HANDOFF_2026-12-26.md`.

*Updated 2026-12-27.*

## Start here

- Work is on **`feature/v1`**, in the worktree `ngg-v1` beside the main folder. Claude Code sessions merge it into `develop` when every test passes, and push both; `main` is the owner's.
- **M0** is built, bar the last dead switches (line 1). Every town founded in the game has the whole world on; the game is called Hearthlines (a working title).
- **M1, a town worth leading:** built. The balance is in `docs/M1_BALANCE.md`. Four measures missed their marks; section 9 found one fault behind them (woodcutters gave their days to charcoal they then refused to burn) and holds the marks the next measure must meet. The final check is on worlds 101 to 160, which nobody looks at before then.
- **M2, the first hour:** built, bar the seams on the regional map and a blind play. Nobody has listened to the sound.
- **M3, quarters:** built (`docs/CITY_QUARTERS.md`). A town past 24 families whose couples find no home may open a side; from there it can grow to a great city, drawn on the map. Families of note rise out of the quarters by name (`QuarterHouses`).
- **M4, cities:** laws, fire, fever, great works, inheritance and debts between families are in the game (`docs/LAWS.md`). Keepers and scripted players make laws by what they believe, and a burnt quarter shows on the map. Left: city market effects checked in play.
- **M5, a living world:** begun (`docs/LIVING_WORLD.md`). Other towns have peoples, harvests, trade and hunger, and newcomers leave real places. Left: that doc's last section.
- **Line 9, smoothness:** the day is lived in parts a few milliseconds long (`docs/ARCHITECTURE.md`, "The day runs in parts"). Normal speed is smooth; ten times speed still has frames over 50 ms. The exported build is not measured yet.
- A bare `City.new()` still has none of the whole world, so the pinned reference towns hold. A test that founds through `main.gd` gets the whole game unless it sets `main.whole_world = false`.

## Decisions that stand (don't reopen without the owner)

- The five fixed points in `DEFINITION_OF_DONE.md`.
- No price caps or floors in barter; families plan needs 1 to 12 months ahead by their values.
- Token budget: writing 70%, planning 20%, testing 10% (`.claude/rules/tokens.md`). Balance claims need a matched measure on sites not used for tuning, its marks written first.
- Agents (owner, 2026-12-26): only for blind plays and for checking saves on risky merges.

## Risks and gotchas

- D: is a spinning disk: run `scripts/dev/fast_logs.ps1` in a new worktree, and import once.
- Relative paths land in the main folder. Use absolute ones.
- `tests/world_map_flow_validation.gd` is flaky (wheel-zoom drift); the gate reruns it once.
- Luck alone moves a town's people at year 8 by about 30. `--meta=reroll` in `divergence_check.gd` measures it.
- Older worktrees: `ngg-auth-runs`, `ngg-authority`, `ngg-market`, `ngg-merge`, `ngg-s-pol1f`, `ngg-s-woodm` and `ngg-sprint` hold uncommitted files. Leave them.
