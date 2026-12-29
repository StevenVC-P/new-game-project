# Menu Review (2026-12-28)

The owner's brief: put the families first, then review every other menu, so that a new player understands what is in front of them. The owner added: a fun tutorial that shows how this game differs from others of its kind, and where the player makes a difference. Built on `feature/menu-review`. How the pages work now: `docs/TOWN_UI.md`.

**The pattern behind most findings:** the screens never said which decisions are the player's and which are the families', and some still gave advice, or controls, from the retired builder mode. So each page now opens by saying who decides what, and those leftovers are gone.

## Screens

"Seen": looked at in captures of the running game. "Tested": a rules test presses it or checks its words. "Read": code only.

| Screen | First decision | What was wrong | What changed | Checked by |
|---|---|---|---|---|
| Families, the list | Whom to look at | Everything about everyone at once; no way to find one | Search, filter, order; a short card each | Tested, seen (new and grown, 1920 and 1366 wide) |
| Families, one home | Why does it do this? | One reason told twice; a place name hid the work; a tent family "has all it needs" | Reasons once, dated, apart from today's conditions; back returns to the same place | Tested, seen |
| Overview | What needs me? | "Build food work", "Mark home plots (P)" from builder mode; "0 days in store, steady" | Words for what the player can really do | Tested, seen |
| Planning | Which land to open | Land came after rarer choices | Open land first; the rest folded | Tested, seen |
| Community | What comes first | Five priorities with no word on what they do | Each says what it asks; the count of changes shows only when there is one | Tested, seen |
| Trade: orders, masters, wagons, buy or levy | What to ask for | "Last good / Next good / Fewer / More" buttons | One line per choice with < and >; terms folded; a blocked button says why | Tested, seen |
| Trade: your nation's laws | Which law to change | Nine buttons that each moved on by one, with no way back | The same < and > lines | Seen |
| Map: workplace and house cards | What is this, and whose? | **Offered "Unassign worker" and any family to assign**, against the rule that families choose their work; "Available labor: 1 / 1 used" | `MapCard`: whose, what goes on, what holds it back; offers only a better building, a fence and upkeep | Tested, seen |
| Map: building sites | Build it first, or call it off | Nothing | Unchanged | Read |
| World atlas | Which country | **A jungle was said to have "Little timber"** | Jungle counts as timber | Tested, seen |
| Regional map | Which site | Ground beside a marker was called recommended where a click would refuse it | The ground speaks for itself | Seen |
| Founding window | Who comes, and with what | Nothing. The first morning's store is what the town has, for every company and load | Unchanged | Tested (`opening_validation`), seen |
| Founding families | A trade each, or none | Nothing | Unchanged | Tested, seen |
| The charter | Two or three promises | Nothing | Unchanged | Tested, seen |
| Start menu, pause, save, load, settings, keys, sizes, colours | | Nothing told a player how the game is played. Saving over a game: the button already turns to "Overwrite". Deleting asks first | "How this game is played" in the pause menu | Seen |
| The first year's guide | | Opened without saying what kind of game this is | Its first card leads to the evening before | Tested, seen |
| Help | | There was none beside the guide | **The evening before** (below) | Tested, seen |

**Not exercised:** the trade-route menu between one's own towns, quarters, battles and sieges, and founding a second town. Nobody has yet played the new screens by hand from start to finish. `tests/visual/realm_capture.gd` does not run on `develop` either (it calls a `Realm.describe_town` that no longer exists).

## The evening before

Four scenes, about two minutes, before a player's first morning: send a founder to work and be refused; say what comes first and see who agrees; ask for, buy or take the families' wood in January; then what is the player's to decide and where. Every answer comes from the town's own rules, and nothing is changed by it. `docs/TOWN_UI.md`, The evening before.

## Barnaby and the gatherer's camp

The decision was sound and its explanation misleading. A gatherer's camp is the hand-work stage of a woodcutter: it makes wood, and timber and firewood are the same good. The page named the place and not the work, and two rules that had both noticed "no one cuts wood" each added the sentence. It now reads "Cuts wood by hand, at its gatherer's camp", with each reason once. Found by reading the code and tested on the brief's own sentence; the original family's game was not replayed.

## Proposed, not built: a family's past decisions

A family keeps only its latest decision, so its page can't show how its choices changed.

- `Household.decision_log`: the last **eight** decisions, each `{day, kind, note}`; the oldest drops off. About 1 KB a family.
- Written where `initiative_note`, `work_review_note` and `home_site_note` are set now, and only when the note changes.
- Saved by itself like other household fields; an older save loads with an empty log. Nothing reads it to decide, so no town plays differently.
- Shown under the family's history, newest first.

## Decisions for the owner

1. **Worker buttons on the map are gone** in towns led by families (every town of the game). To have them back: `CityBuildingOverlay.draw`, the `influence.enabled` branch.
2. **The decision log:** build it as proposed?
3. **`FirstCountry` doesn't count jungle as woodland either** when it scores countries to suggest. Left alone, because it would change which places a new player is offered.
4. **Six founders share few engraved faces**, and side by side in the evening two may look alike. More faces can be made with the PC's picture model.

## Before and after

The same pages, not always the same town.

| | Before | After |
|---|---|---|
| Families | ![](media/menus/families_before.jpg) | ![](media/menus/families_after.jpg) |
| One family | ![](media/menus/one_family_before.jpg) | ![](media/menus/one_family_after.jpg) |
| Overview | ![](media/menus/overview_before.jpg) | ![](media/menus/overview_after.jpg) |
| Planning | ![](media/menus/planning_before.jpg) | ![](media/menus/planning_after.jpg) |
| Community | ![](media/menus/community_before.jpg) | ![](media/menus/community_after.jpg) |
| Trade (no picture from before) | | ![](media/menus/trade_after.jpg) |
| Map card | ![](media/menus/map_card_before.jpg) | ![](media/menus/map_card_after.jpg) |
| Beside a marker | ![](media/menus/site_before.jpg) | ![](media/menus/site_after.jpg) |

The evening before: ![](media/menus/evening_send.jpg) ![](media/menus/evening_lead.jpg) ![](media/menus/evening_winter.jpg) ![](media/menus/evening_yours.jpg)
