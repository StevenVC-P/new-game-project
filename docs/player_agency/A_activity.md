# Player Agency A: How Much the Player Is Offered and Does

Owner request 2026-11-07 (option A of "The Player's Hand"). Branch `feature/player-agency`; nothing merged or pushed.

## Method

`tests/sim/attention_observer.gd` reads what the town sidebar would show each day (`SidebarOverviewPage.get_attention`) and the openings outside it, and changes nothing. A two-year town ends identical with it on and off.
- **Decision:** a card with a button that acts on the town (an appeal, a land tool, a trade, the militia, a building), or that opens the community page, where wisdoms and the priority are chosen.
- **Notification:** a card with nothing to do, or a button that only opens a list to read.

`tests/sim/attention_report.gd` reports at the owner's pace of one game month per real minute.
- **New decision:** a card shown in a minute that wasn't shown at all the minute before. Cards that differ only by a number ("3 families are thinking of leaving") count as one. Cards that flicker day to day therefore count once.
- **Standing decision:** a decision card open the whole minute.

Runs: 5 lands × 3 starts, 10 years (120 minutes), ordinary, pooled. Three players:
- **none:** no player, which shows what the game offers;
- **attentive:** checks weekly and answers warning cards with the appeals they offer;
- **steward:** every existing lever (see B).

## How much is offered (no player)

| Minutes | New decisions per 10 min | Minutes with a new decision | Minutes between new decisions | New notifications per 10 min |
|---|---|---|---|---|
| 0–30 | 3.0 (1.3–9.3) | 20% | 2 (1–22) | 2.3 |
| 30–60 | 1.0 (0–3.3) | 10% | 3 (1–18) | 0.7 |
| 60–120 | 1.7 (0–3.5) | 15% | 3 (1–32) | 1.2 |

Medians across towns, with ranges in brackets.
- **Founding is the busy part.** The first half hour offers three times the decisions of the next.
- **After that, 85–90% of minutes bring nothing new to decide.** New decisions come in clusters (the median gap is 2–3 minutes) separated by long quiet stretches (up to half an hour).
- **About one decision is always standing open:** mostly "No clothing to be had" (plan a herder's fold) and "The town grows less food than it eats". These are open for months, so they read as background, not choices.
- **The game doesn't get busier as the town grows.** Minutes 60–120 offer no more than minutes 30–60.
- **By land:** fertile valleys offer the most in the first half hour (4.3 per 10 min), and forested towns go quietest later (0.3–0.8 per 10 min).

## What the player does

| Player | Acts per 10 min (0–30 / 30–60 / 60–120) | What the acts are |
|---|---|---|
| attentive | 4.7 / 4.0 / 3.7 | Appeals for food and wood when the cards warn |
| steward | 7.7 / 6.0 / 5.2 | Appeals, trades, planning (fences, storehouses), a road out, a tool commission, land to till |

At Village stage the Speaker can be appointed in every month, and no stand-in ever does it. That's a standing decision no player model uses.

## What the cards are

The most-shown cards, across the unattended towns:

| Card | Kind | Shown |
|---|---|---|
| Workplaces stand empty | notification | 77% of days |
| Timber is running out | notification | 52% |
| The town grows less food than it eats | decision | 51% |
| No clothing to be had | decision | 38% |
| Tools are running out | decision | 34% |
| Workplaces are wearing down | notification | 33% |

- **The two most frequent cards offer nothing to do.** "Workplaces stand empty" and "Timber is running out" have no button.
- **Some cards flicker:** "Hearths are going cold" started 601 times but was shown on only 5% of days.
- **A card's kind depends on the moment.** "Firewood will run short" is a decision until an appeal is made, then a notification, because its button goes away.

## What this means

The owner's question was whether the player is busy or bored watching. Measured, a player gets a burst of real decisions at founding. After that, something new to decide arrives in roughly one minute in seven, and long stretches pass with nothing new, while one or two old decisions sit open in the background. The busiest a skilled player gets is about one act a minute, and most of those acts answer warnings rather than shape the town.

Notes on measurement:
- The minute is the unit here, because the owner's pace makes one game month one real minute. Day-level counts, also in the report, overstate this through flicker.
- These towns are pooled. The compacts may change the picture, and those runs were not measured for A.
