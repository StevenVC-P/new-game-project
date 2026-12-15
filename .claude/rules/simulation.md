---
paths:
  - "scripts/domain/**"
  - "scripts/simulation/**"
  - "tests/sim/**"
---

# Simulation and balance

- Every economy number lives in `scripts/domain/economy_balance.gd`. Don't put rates inline.
- Buildings are never placed finished in play: `City.add_building` is what a finished project calls. City's helpers hold the city weakly.
- Decisions are scored terms with reasons and seeded noise. Keep the reasons, because traces and the UI show them.
- Don't tune away household, population or labor tensions without an owner decision. Don't tune to make results look good, and don't create shortages artificially.
- Measure a change with matched runs: same seeds and sites, the change on against off, weights fixed before the comparison. If a result is bad, isolate the cause with switches (`--no-…`, `--meta=…`) and give the owner options; don't retune. The `matched-runs` skill has the procedure.
- Report costs honestly: a feature that loses towns or people says so with the numbers.
