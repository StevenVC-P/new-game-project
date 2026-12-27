# Handoff

What is true right now. The plan and the finish line: **`docs/DEFINITION_OF_DONE.md`**. Everything before it: `docs/archive/HANDOFF_2026-12-26.md`.

*Updated 2026-12-27.*

## Start here

- Work is on **`feature/v1`**, in the worktree `ngg-v1` beside the main folder. Claude Code sessions merge it into `develop` when every test passes, and push both; `main` is the owner's.
- **M0** is built, bar the last dead switches (line 1). Every town founded in the game has the whole world on; the game is called Hearthlines (a working title).
- **M1, a town worth leading:** built. The balance is in `docs/M1_BALANCE.md`. A led town now survives on unused land (12 worlds of 12), but careless play does as well as careful, so line 3 is **not met** (section 9). Next: which of the careful player's habits cost it. The final check is on worlds 101 to 160, which nobody looks at before then.
- **M2, the first hour:** built, bar the seams on the regional map and a blind play. Nobody has listened to the sound.
- **M3, quarters:** built (`docs/CITY_QUARTERS.md`). A town past 24 families whose couples find no home may open a side; from there it can grow to a great city, drawn on the map. Families of note rise out of the quarters by name (`QuarterHouses`).
- **M4, cities:** laws, fire, fever, great works, inheritance and debts between families are in the game (`docs/LAWS.md`). Keepers and scripted players make laws by what they believe, and a burnt quarter shows on the map. Left: city market effects checked in play.
- **M5, a living world:** built (`docs/LIVING_WORLD.md`). Other towns have peoples, rulers, harvests, trade and hunger; newcomers leave real places; houses marry; settled land gets towns; a town can be taken in hand and let go again. Line 8's hundred-year check is still to run.
- **M6, the long climb:** begun. The realm's story is told on its own page (`RealmTelling`), and the clock has a 30x speed. Left: the 60-year campaigns by three roads, pacing, the mint, governors.
- **Older saves:** a save whose second town was founded after its first year may show different borders on the regional map, because a nation's age is now counted from the day its town was founded.
- **Line 9, smoothness:** the day is lived in parts a few milliseconds long (`docs/ARCHITECTURE.md`, "The day runs in parts"). Normal speed is smooth; ten times speed still has frames over 50 ms, and a day's cost grows with every family in every town the player holds, so 10x and 30x can't keep up with a large realm. `campaign.gd --parts` prints what each part of a day costs. The exported build is not measured yet.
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
