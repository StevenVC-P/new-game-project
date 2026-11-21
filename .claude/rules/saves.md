---
paths:
  - "scripts/persistence/**"
  - "scripts/domain/**"
  - "scripts/main.gd"
  - "tests/save_game_validation.gd"
---

# Saves

Design: `docs/SAVED_GAMES.md`.

- **State that steers play must be saved,** even if it looks like a cache. Domain fields save automatically; new object-valued domain fields, caches and new `main.gd` state need a line in `GameState`.
- `tests/save_game_validation.gd` only catches what its town exercises. A new system needs its own save case (save, load, play on, compare).
- **Saves rebuild their planet from its seed.** Changing `WorldGenerator` or `WorldFieldBuilder` output changes the world fingerprint, and existing saves refuse to load. Say so in the commit if a change does it.
- Decisions use seeded noise (`FamilyInitiative.get_noise`) so a loaded game decides as the original would have. Never use an unseeded or shared RNG in a decision.
