---
paths:
  - "scripts/main.gd"
  - "scripts/app.gd"
  - "scenes/**"
  - "scripts/ui/**"
---

# Main scene and UI

`main.gd`, `main.tscn` and `app.tscn` are high-risk (`AGENTS.md`): change them only for the assigned goal, and say why.

- No new simulation logic in `main.gd`. Put it in `scripts/domain/`; `main.gd` forwards input and carries out what the sidebar asks (`apply_city_action`).
- A click that switches views must call `get_viewport().set_input_as_handled()`, or the newly shown view gets the same click. Map clicks go through the views (`map_clicked`).
- Never draw the town in `main.gd`'s `_draw`. The town map has its own view (`docs/TOWN_MAP.md`).
- Town UI design: `docs/TOWN_UI.md`. Which sidebar pages a town shows can depend on its rules: check that a new card is visible under the rules the default game uses.
