---
paths:
  - "tests/**"
  - "scripts/*.ps1"
  - "scripts/*.sh"
---

# Tests and runners

Every test and its command: `docs/TESTING.md`.

- Tests extend `SceneTree` and quit with a non-zero code on failure. `scripts/run_tests.ps1` runs every one in `tests/` (not `sim/`, `visual/` or `benchmarks/`) and only picks up files whose first line is `extends SceneTree`.
- **At most four Godot processes at once** (the owner's limit), counting comparison runs in other worktrees.
- Write Godot output to a file, then filter it. Piping Godot's household log stalls it on Windows, and `Select-Object -First N` kills the process (exit 255, which is not a test failure).
- Headless, the root window is 64×64: tests that click or lay out panels set `root.size` first. Streaming takes seconds, so wait on wall-clock time, not frame counts.
- A new `class_name` script needs an import pass (`scripts/validate_project.ps1`) before tests can see it.
- Known flaky: `tests/world_map_flow_validation.gd` (wheel-zoom drift, about 2 runs in 8 on a busy machine). Rerun once before counting it as failed.
- Save-using tests write to a save folder of their own process, so they can run side by side.
- Visual checks need a real window (`tests/visual/*_capture.gd`). Stop only Godot processes your run started, never the owner's open editor.
