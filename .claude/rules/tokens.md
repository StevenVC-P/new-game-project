# Development per token (owner, 2026-12-13)

Every tool call re-reads the caller's whole context. In the 2026-11-27 sprint, reading and testing took about 80% of the tokens and writing code about 7% (measured from the session logs).

**Budget (owner, 2026-12-14): writing 70%, planning 20%, testing 10%** of the weighted tokens. Every call re-reads its context, so the split follows the calls: most of them have to be edits. `python scripts/dev/token_budget.py --since <time>` measures it; report it when a milestone closes. On 2026-12-14 it stood at writing 19%, planning 67%, testing 14%.

- **Plan once, at the director.** The director reads enough to write the brief, and the brief names the functions and line ranges to change and the test to add. The builder reads only those, then writes.
- **Write in large steps.** A whole function or a whole new file in one Edit or Write, not line by line. A new system goes in its own file under `scripts/domain/`.
- **Test once.** The builder parse-checks as it goes (`check_gd.ps1 -Changed`), runs the gate once before its last commit and one smoke run, and the director doesn't rerun them.
- **Wait for notices, don't poll.** Start long runs with `run_in_background` and wait for the completion notice. The guard blocks sleeps of 10 seconds or more outside the background.
- **Read narrowly.** Find code with `scripts/dev/project_index.py`, Grep or `docs/ARCHITECTURE.md`, then Read the lines you need. The guard blocks printing a whole `.gd`, `.md`, `.tscn` or `.tres` file through the shell.
- **Measure at the point of decision.** A milestone that ships off by default needs the gate and one smoke run. Matched measures (the `matched-runs` skill) run when something is proposed as the default, several milestones batched into one measure.
- **Two failed fixes, then the premise.** When a second fix fails the same smoke check, stop patching. Write down the assumption both fixes share and test it directly.
- **Hand over whole tasks.** A director gives an agent the files and lines to start from and a whole milestone, and doesn't repeat the agent's checks itself.
