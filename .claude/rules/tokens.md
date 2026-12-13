# Development per token (owner, 2026-12-13)

Every tool call re-reads the caller's whole context. In the 2026-11-27 sprint, reading and testing took about 80% of the tokens and writing code about 7% (measured from the session logs).

- **Wait for notices, don't poll.** Start long runs with `run_in_background` and wait for the completion notice. The guard blocks sleeps of 10 seconds or more outside the background.
- **Read narrowly.** Find code with `scripts/dev/project_index.py`, Grep or `docs/ARCHITECTURE.md`, then Read the lines you need. The guard blocks printing a whole `.gd`, `.md`, `.tscn` or `.tres` file through the shell.
- **Measure at the point of decision.** A milestone that ships off by default needs the gate and one smoke run. Matched measures (the `matched-runs` skill) run when something is proposed as the default, several milestones batched into one measure.
- **Two failed fixes, then the premise.** When a second fix fails the same smoke check, stop patching. Write down the assumption both fixes share and test it directly.
- **Hand over whole tasks.** A director gives an agent the files and lines to start from and a whole milestone, and doesn't repeat the agent's checks itself.
