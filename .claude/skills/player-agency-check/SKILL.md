---
name: player-agency-check
description: Evaluate a feature or build from the player's seat. Checks how often the player decides (rhythm and spikes), whether answers matter (good play against none and bad play, play against site), whether a card shows the consequences of its answers, and whether play became watching. Uses the attention observer, the stand-in players and summarize_play.py. Use for any player-facing change before it is called done, and in a sprint's evaluate step.
argument-hint: "<feature or label> [base label]"
---

# Player agency check

Feature: $ARGUMENTS

The owner judges the game by two things (FAMILIES_LEAD_PLAY.md): **a steady rhythm of light decisions with occasional spikes of management**, and **towns that turn out differently across playthroughs** from mixes of culture and economics. Play must matter more than the site (FOUNDING_AND_LEADERSHIP.md).

## 1. Read before running (cheap)
- Which decisions does the feature create or change: a petition, a council lever, something to build, a policy? List each with the information its card shows.
- **The consequence test:** for each answer, does the card show what it costs? The calling trap was a "yes" that took a food producer off the land without saying so.
- **The watching test:** after the feature, what does the player do in a quiet season?

## 2. Measure (with the `sim-scientist`, or yourself with the scripts)
The petition stand-ins (strict, wise, generous, led_wise) and `tests/sim/summarize_play.py` come with `feature/families-lead-play` (FL1). On a base without it, use the players `none,careless,led` and `sim_digest.py` only.
One batch, five site kinds by three starts, five years, `--compact=shared`, with attention logs:
```
.\scripts\run_divergence.ps1 -Label <L> -Conditions ordinary -Policies none,strict,wise,generous,led_wise -Starts 3 -Years 5 -Extra "--compact=shared --attention-log=test-logs/att/<L>" -Parallel 3
python tests/sim/summarize_play.py --div=test-logs/div/<L> --att=test-logs/att/<L> --year=5 --label=<L>
python scripts/dev/sim_digest.py test-logs/div/<L> --by policy
```
Against the base when given: `python scripts/dev/sim_digest.py --base <base> --new <L>`.

## 3. Judge, with the numbers
| Question | Measure | Good |
|---|---|---|
| Decides often? | minutes with a new decision; longest quiet stretch | above half the minutes; no quiet stretch over about five minutes |
| Spikes? | minutes with 3+ new decisions; whether councils gather decisions | some, at the seasons, not a steady drip |
| Too busy? | pauses per real minute (auto-pause) | about one every three minutes or less |
| Answers matter? | people and towns ok: wise against none, strict and generous | wise clearly above none; the bad players below none |
| Play beats the site? | spread across players at one site against spread across sites for one player | the player spread is larger (the owner's test) |
| Divergence? | value_entropy, trades, wealth_gini across sites and players | towns differ, and not only by site |

## 4. Report (in the sprint, to BOARD → Findings; otherwise to the feature's doc)
Rhythm, impact and divergence, each with the numbers and a verdict, plus any trap card (an answer whose cost the card hides). Recommend the smallest fix for each failure. Never retune the stand-in players to make a result look better. If the wise player is wrong, say so and show it with a switch (as `--meta=wise_refuses_callings` did).
