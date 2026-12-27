# Handoff

What is true right now. The plan and the finish line: **`docs/DEFINITION_OF_DONE.md`**. Everything before it: `docs/archive/HANDOFF_2026-12-26.md`.

*Updated 2026-12-26.*

## Start here

- Work is on **`feature/v1`**, in the worktree `ngg-v1` beside the main folder. One merge into `develop` is offered per milestone (the guard asks the owner); pushes and `main` are the owner's.
- **Milestone M0** is built and its gate is green (e1184e3). Left: a new Windows build measured at ten times speed, and removing the last dead switches (line 1). In it: every town founded in the game has the whole world on (`main.gd`, `whole_world`), the trial choices are gone, a town is named for a founder and can be renamed (Esc, Your town), the project is called Hearthlines (a working title) and saves in its own folder (`%APPDATA%\Hearthlines`).
- **Milestone M1** has begun. **Its first measure says leading a town makes it worse** (`docs/M1_BALANCE.md`); finding out why comes before anything new. Built, not yet measured for balance: what families do about leaders they distrust (`TownMood`), who owns the workshops (`TownTenure`), the founding companies (`FoundingCompany`: the world offers three, chosen in the founding window), weather (`TownWeather`: shared by region, with signs, and one answer when crops fail), and scripted players with a temper, a company and a change of mind (`tests/sim/playstyles.gd`). Next: balance food, wood and tools with these on; give the living market a saved field and turn it on.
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
